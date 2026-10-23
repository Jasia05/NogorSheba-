import 'dart:async';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:tflite_flutter/tflite_flutter.dart';

import '../config/app_constants.dart';
import 'detection_geometry.dart';

/// একটি ডিটেকশন। x, y, w, h upright ফ্রেমের 0..1 অনুপাতে।
class Recognition {
  final String label;
  final double score;
  final double x;
  final double y;
  final double w;
  final double h;

  Recognition({
    required this.label,
    required this.score,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  Rect get rect => Rect.fromLTWH(x, y, w, h);

  @override
  String toString() => '$label (${(score * 100).toStringAsFixed(1)}%)';
}

/// একটি ফ্রেমের ডিটেকশন ফলাফল ও সময়ের হিসাব।
class DetectionOutput {
  final List<Recognition> recognitions;

  /// Upright ফ্রেমের মাপ (বক্সকে প্রিভিউতে বসাতে লাগে)।
  final int frameWidth;
  final int frameHeight;
  final double preprocessMs;
  final double inferenceMs;
  final double postprocessMs;

  /// অনুরোধ করলে এই ফ্রেমের হুবহু মডেল ইনপুট (ডিবাগ/self-test)।
  final TransferableTypedData? capturedInput;

  /// কনটেন্টের গড় উজ্জ্বলতা ও তার std dev (luma, 0..1)।
  final double brightness;
  final double brightnessStdDev;

  /// ফ্রেম অন্ধকার/একরঙা হওয়ায় inference বাদ দেওয়া হলে কারণ; না হলে null।
  final String? skippedReason;

  const DetectionOutput({
    required this.recognitions,
    required this.frameWidth,
    required this.frameHeight,
    required this.preprocessMs,
    required this.inferenceMs,
    required this.postprocessMs,
    this.capturedInput,
    this.brightness = 0,
    this.brightnessStdDev = 0,
    this.skippedReason,
  });
}

enum FrameFormat { bgra8888, rgba8888, yuv420 }

class RawPlane {
  final TransferableTypedData data;
  final int bytesPerRow;
  final int bytesPerPixel;

  RawPlane(Uint8List bytes, {required this.bytesPerRow, int? bytesPerPixel})
      : data = TransferableTypedData.fromList([bytes]),
        bytesPerPixel = bytesPerPixel ?? 1;
}

/// Worker isolate-এ পাঠানোর জন্য ক্যামেরা/ছবির কাঁচা ফ্রেম।
/// yuv420: 3 plane = planar (Android), 2 plane = NV12, 1 plane = NV21।
class RawFrame {
  final FrameFormat format;
  final int width;
  final int height;

  /// ফ্রেমকে upright করতে clockwise ঘোরানোর ডিগ্রি (0/90/180/270)।
  final int rotationDegrees;
  final List<RawPlane> planes;

  RawFrame({
    required this.format,
    required this.width,
    required this.height,
    required this.rotationDegrees,
    required this.planes,
  });
}

/// মডেলের ইনপুট/আউটপুট আকার (মডেল থেকে পড়া, hardcode নয়)।
class ModelSpec {
  final int inputSize;
  final bool channelsFirst;
  final int numClasses;
  final int numAnchors;

  const ModelSpec({
    required this.inputSize,
    required this.channelsFirst,
    required this.numClasses,
    required this.numAnchors,
  });

  /// YOLOv8 ইনপুট [1,3,S,S] বা [1,S,S,3], আউটপুট [1, 4+classes, anchors] যাচাই।
  factory ModelSpec.fromInterpreter(Interpreter interpreter) {
    final input = interpreter.getInputTensor(0);
    final output = interpreter.getOutputTensor(0);
    final inShape = input.shape;
    final outShape = output.shape;

    if (input.type != TensorType.float32 || output.type != TensorType.float32) {
      throw UnsupportedError(
          'Model input/output must be float32 (got ${input.type}/${output.type})');
    }
    final bool channelsFirst;
    final int size;
    if (inShape.length == 4 && inShape[1] == 3 && inShape[2] == inShape[3]) {
      channelsFirst = true;
      size = inShape[2];
    } else if (inShape.length == 4 &&
        inShape[3] == 3 &&
        inShape[1] == inShape[2]) {
      channelsFirst = false;
      size = inShape[1];
    } else {
      throw UnsupportedError('Unsupported model input shape $inShape');
    }
    if (outShape.length != 3 || outShape[1] < 5 || outShape[1] > outShape[2]) {
      throw UnsupportedError(
          'Expected YOLOv8 output [1, 4+classes, anchors], got $outShape');
    }
    return ModelSpec(
      inputSize: size,
      channelsFirst: channelsFirst,
      numClasses: outShape[1] - 4,
      numAnchors: outShape[2],
    );
  }
}

/// Main isolate থেকে ব্যবহারের জন্য worker isolate-এর handle।
/// Worker নিজেই preprocessing, inference ও NMS করে; UI thread শুধু ফ্রেম কপি করে।
class DetectorWorker {
  final SendPort _commands;
  final Map<int, Completer<Object?>> _pending = {};
  int _nextId = 0;
  bool _alive = true;

  DetectorWorker._(this._commands);

  /// Worker isolate বন্ধ হয়ে গেলে false (তখন আর ডিটেকশন চলবে না)।
  bool get isAlive => _alive;

  static Future<DetectorWorker> spawn() async {
    final responses = ReceivePort();
    final exits = ReceivePort();
    await Isolate.spawn(_workerMain, responses.sendPort,
        debugName: 'hazard-detector',
        onExit: exits.sendPort,
        onError: exits.sendPort);
    final commandPort = Completer<SendPort>();
    DetectorWorker? worker;
    responses.listen((msg) {
      if (msg is SendPort) {
        commandPort.complete(msg);
      } else if (msg is _Reply) {
        worker!._handleReply(msg);
      }
    });
    // Worker মারা গেলে অপেক্ষমাণ সব অনুরোধ ব্যর্থ, যাতে কেউ চিরকাল আটকে না থাকে
    exits.listen((msg) {
      worker?._onDied("Detector isolate stopped: $msg");
    });
    return worker = DetectorWorker._(await commandPort.future);
  }

  void _onDied(String reason) {
    _alive = false;
    final pending = _pending.values.toList();
    _pending.clear();
    for (final c in pending) {
      c.completeError(StateError(reason));
    }
  }

  /// Main isolate-এ তৈরি interpreter-কে worker-এ যুক্ত করে একবার warm-up চালায়।
  /// Delegate ব্যর্থ হলে error ছোড়ে। ফেরত দেয় warm-up সময় (ms)।
  Future<double> attach(
      int interpreterAddress, ModelSpec spec, List<String> labels) async {
    return await _request(
        (id) => _AttachRequest(id, interpreterAddress, spec, labels)) as double;
  }

  /// শেষবার মডেলে দেওয়া ইনপুট টেনসরের কপি (ডিবাগ: মডেল কী দেখছে)।
  /// এখনও কোনো ফ্রেম প্রসেস না হলে null।
  Future<Float32List?> lastInput() async {
    final data =
        await _request((id) => _InputDumpRequest(id)) as TransferableTypedData?;
    return data?.materialize().asFloat32List();
  }

  Future<DetectionOutput> detect(RawFrame frame, double threshold,
      {bool captureInput = false, bool skipUnusableFrames = true}) async {
    return await _request((id) => _DetectRequest(
            id, frame, threshold, captureInput, skipUnusableFrames))
        as DetectionOutput;
  }

  Future<Object?> _request(Object Function(int id) build) {
    if (!_alive) return Future.error(StateError('Detector isolate stopped'));
    final id = _nextId++;
    final completer = Completer<Object?>();
    _pending[id] = completer;
    _commands.send(build(id));
    return completer.future;
  }

  void _handleReply(_Reply reply) {
    final completer = _pending.remove(reply.id);
    if (completer == null) return;
    if (reply.error != null) {
      completer.completeError(StateError(reply.error!));
    } else {
      completer.complete(reply.result);
    }
  }
}

// ─────────────────────────── Worker isolate ───────────────────────────

class _AttachRequest {
  final int id;
  final int address;
  final ModelSpec spec;
  final List<String> labels;
  _AttachRequest(this.id, this.address, this.spec, this.labels);
}

class _DetectRequest {
  final int id;
  final RawFrame frame;
  final double threshold;
  final bool captureInput;
  final bool skipUnusableFrames;
  _DetectRequest(this.id, this.frame, this.threshold, this.captureInput,
      this.skipUnusableFrames);
}

class _InputDumpRequest {
  final int id;
  _InputDumpRequest(this.id);
}

class _Reply {
  final int id;
  final Object? result;
  final String? error;
  _Reply(this.id, {this.result, this.error});
}

/// Worker-এর নিজস্ব interpreter view ও buffer (main isolate-এর সাথে ভাগ হয় না)।
class _WorkerState {
  final Interpreter interpreter;
  final Tensor inputTensor;
  final Tensor outputTensor;
  final ModelSpec spec;
  final List<String> labels;
  final Float32List input;
  final Float32List output;
  LetterboxGeometry? geometry;
  bool hasProcessedFrame = false;

  _WorkerState(this.interpreter, this.spec, this.labels)
      : inputTensor = interpreter.getInputTensor(0),
        outputTensor = interpreter.getOutputTensor(0),
        input = Float32List(3 * spec.inputSize * spec.inputSize),
        output = Float32List((4 + spec.numClasses) * spec.numAnchors);

  void invoke() {
    inputTensor.data = input.buffer.asUint8List();
    interpreter.invoke();
    output.buffer.asUint8List().setAll(0, outputTensor.data);
  }
}

void _workerMain(SendPort mainPort) {
  final commands = ReceivePort();
  mainPort.send(commands.sendPort);
  _WorkerState? state;

  commands.listen((msg) {
    if (msg is _AttachRequest) {
      try {
        state = null;
        final s = _WorkerState(
          Interpreter.fromAddress(msg.address, allocated: true),
          msg.spec,
          msg.labels,
        );
        final sw = Stopwatch()..start();
        s.invoke(); // warm-up; delegate সমস্যা থাকলে এখানেই ধরা পড়ে
        state = s;
        mainPort.send(_Reply(msg.id, result: sw.elapsedMicroseconds / 1000));
      } catch (e) {
        mainPort.send(_Reply(msg.id, error: e.toString()));
      }
    } else if (msg is _InputDumpRequest) {
      final s = state;
      mainPort.send(_Reply(msg.id,
          result: s == null || !s.hasProcessedFrame
              ? null
              : TransferableTypedData.fromList([s.input])));
    } else if (msg is _DetectRequest) {
      final s = state;
      if (s == null) {
        mainPort.send(_Reply(msg.id, error: 'Model not attached'));
        return;
      }
      try {
        mainPort.send(_Reply(msg.id,
            result: _detect(s, msg.frame, msg.threshold,
                captureInput: msg.captureInput,
                skipUnusableFrames: msg.skipUnusableFrames)));
      } catch (e) {
        mainPort.send(_Reply(msg.id, error: e.toString()));
      }
    }
  });
}

DetectionOutput _detect(_WorkerState s, RawFrame frame, double threshold,
    {bool captureInput = false, bool skipUnusableFrames = true}) {
  final sw = Stopwatch()..start();
  final rotated = frame.rotationDegrees % 180 != 0;
  final uprightW = rotated ? frame.height : frame.width;
  final uprightH = rotated ? frame.width : frame.height;
  final size = s.spec.inputSize;
  var g = s.geometry;
  if (g == null || !g.matches(uprightW, uprightH, size)) {
    g = s.geometry = LetterboxGeometry(
        frameWidth: uprightW, frameHeight: uprightH, inputSize: size);
  }

  final light = fillInputTensor(
    frame: frame,
    planes: [for (final p in frame.planes) p.data.materialize().asUint8List()],
    geometry: g,
    channelsFirst: s.spec.channelsFirst,
    out: s.input,
  );
  final preprocessMs = sw.elapsedMicroseconds / 1000;
  s.hasProcessedFrame = true;

  // অন্ধকার বা একরঙা ফ্রেমে (ঢাকা লেন্স, পকেট, আলোহীন রাত) মডেল ভুল করে
  // "গর্ত" বলে, তাই inference-ই চালানো হয় না
  final unusable = skipUnusableFrames ? unusableFrameReason(light) : null;
  if (unusable != null) {
    return DetectionOutput(
      recognitions: const [],
      frameWidth: uprightW,
      frameHeight: uprightH,
      preprocessMs: preprocessMs,
      inferenceMs: 0,
      postprocessMs: 0,
      brightness: light.mean,
      brightnessStdDev: light.stdDev,
      skippedReason: unusable,
      capturedInput:
          captureInput ? TransferableTypedData.fromList([s.input]) : null,
    );
  }

  sw.reset();
  s.invoke();
  final inferenceMs = sw.elapsedMicroseconds / 1000;

  sw.reset();
  final recognitions = decodeYoloOutput(
    output: s.output,
    numClasses: s.spec.numClasses,
    numAnchors: s.spec.numAnchors,
    labels: s.labels,
    geometry: g,
    threshold: threshold,
  );
  return DetectionOutput(
    recognitions: recognitions,
    frameWidth: uprightW,
    frameHeight: uprightH,
    preprocessMs: preprocessMs,
    inferenceMs: inferenceMs,
    postprocessMs: sw.elapsedMicroseconds / 1000,
    brightness: light.mean,
    brightnessStdDev: light.stdDev,
    capturedInput:
        captureInput ? TransferableTypedData.fromList([s.input]) : null,
  );
}

/// RawFrame-এর upright পিক্সেল পড়ার সাহায্যকারী (BGRA/RGBA/YUV420, rotation সহ)।
/// Inference ইনপুট ও ড্যাশক্যাম ছবি দুটোই এটা ব্যবহার করে।
class FramePixelReader {
  final FrameFormat format;
  final int width;
  final int height;
  final int rotation;
  final Uint8List p0;
  final int bpr0;
  final Uint8List? p1;
  final int bpr1;
  final int bpp1;
  final Uint8List? p2;
  final int bpr2;
  final int bpp2;

  FramePixelReader(RawFrame frame, List<Uint8List> planes)
      : format = frame.format,
        width = frame.width,
        height = frame.height,
        rotation = frame.rotationDegrees % 360,
        p0 = planes[0],
        bpr0 = frame.planes[0].bytesPerRow,
        p1 = planes.length > 1 ? planes[1] : null,
        bpr1 = planes.length > 1 ? frame.planes[1].bytesPerRow : 0,
        bpp1 = planes.length > 1 ? frame.planes[1].bytesPerPixel : 1,
        p2 = planes.length > 2 ? planes[2] : null,
        bpr2 = planes.length > 2 ? frame.planes[2].bytesPerRow : 0,
        bpp2 = planes.length > 2 ? frame.planes[2].bytesPerPixel : 1;

  int get uprightWidth => rotation % 180 == 0 ? width : height;
  int get uprightHeight => rotation % 180 == 0 ? height : width;

  /// Upright (u, v) পিক্সেলের রং 0xRRGGBB হিসেবে।
  int rgbAt(int u, int v) {
    // Upright (u, v) → সোর্স ফ্রেম (sx, sy)
    int sx, sy;
    switch (rotation) {
      case 90:
        sx = v;
        sy = height - 1 - u;
      case 180:
        sx = width - 1 - u;
        sy = height - 1 - v;
      case 270:
        sx = width - 1 - v;
        sy = u;
      default:
        sx = u;
        sy = v;
    }

    int r, g, b;
    if (format == FrameFormat.yuv420) {
      final y = p0[sy * bpr0 + sx];
      final uvRow = sy >> 1;
      final uvCol = sx >> 1;
      int cb, cr;
      if (p2 != null) {
        cb = p1![uvRow * bpr1 + uvCol * bpp1];
        cr = p2![uvRow * bpr2 + uvCol * bpp2];
      } else if (p1 != null) {
        final o = uvRow * bpr1 + uvCol * 2; // NV12
        cb = p1![o];
        cr = p1![o + 1];
      } else {
        final o = height * bpr0 + uvRow * bpr0 + uvCol * 2; // NV21
        cr = p0[o];
        cb = p0[o + 1];
      }
      r = (y + 1.402 * (cr - 128)).round().clamp(0, 255);
      g = (y - 0.344136 * (cb - 128) - 0.714136 * (cr - 128))
          .round()
          .clamp(0, 255);
      b = (y + 1.772 * (cb - 128)).round().clamp(0, 255);
    } else {
      final o = sy * bpr0 + sx * 4;
      if (format == FrameFormat.bgra8888) {
        b = p0[o];
        g = p0[o + 1];
        r = p0[o + 2];
      } else {
        r = p0[o];
        g = p0[o + 1];
        b = p0[o + 2];
      }
    }
    return (r << 16) | (g << 8) | b;
  }
}

/// ফ্রেমের উজ্জ্বলতা (luma, 0..1): গড় ও standard deviation (padding বাদে)।
typedef FrameLightStats = ({double mean, double stdDev});

/// ফ্রেমকে ঘুরিয়ে (rotation), letterbox করে, 0..1 RGB float হিসেবে মডেল ইনপুটে লেখে।
/// channelsFirst হলে লেআউট [1,3,S,S], না হলে [1,S,S,3]।
/// সাথে কনটেন্টের উজ্জ্বলতার পরিসংখ্যান ফেরত দেয় (অন্ধকার/ঢাকা লেন্স ধরতে)।
FrameLightStats fillInputTensor({
  required RawFrame frame,
  required List<Uint8List> planes,
  required LetterboxGeometry geometry,
  required bool channelsFirst,
  required Float32List out,
}) {
  final size = geometry.inputSize;
  final area = size * size;
  out.fillRange(0, out.length, kLetterboxPadValue);

  final reader = FramePixelReader(frame, planes);
  final cw = geometry.contentWidth;
  final ch = geometry.contentHeight;

  // Letterbox কনটেন্ট পিক্সেল → upright ফ্রেম পিক্সেল (nearest neighbour)
  final uOf = Int32List(cw);
  for (var dx = 0; dx < cw; dx++) {
    uOf[dx] = min(((dx + 0.5) * geometry.frameWidth / cw).floor(),
        geometry.frameWidth - 1);
  }
  final vOf = Int32List(ch);
  for (var dy = 0; dy < ch; dy++) {
    vOf[dy] = min(((dy + 0.5) * geometry.frameHeight / ch).floor(),
        geometry.frameHeight - 1);
  }

  var lumaSum = 0.0;
  var lumaSqSum = 0.0;
  for (var dy = 0; dy < ch; dy++) {
    final v = vOf[dy];
    final rowBase = (dy + geometry.padY) * size + geometry.padX;
    for (var dx = 0; dx < cw; dx++) {
      final rgb = reader.rgbAt(uOf[dx], v);
      final r = (rgb >> 16) / 255.0;
      final g = ((rgb >> 8) & 0xff) / 255.0;
      final b = (rgb & 0xff) / 255.0;
      final luma = 0.299 * r + 0.587 * g + 0.114 * b;
      lumaSum += luma;
      lumaSqSum += luma * luma;

      final idx = rowBase + dx;
      if (channelsFirst) {
        out[idx] = r;
        out[area + idx] = g;
        out[2 * area + idx] = b;
      } else {
        final o = idx * 3;
        out[o] = r;
        out[o + 1] = g;
        out[o + 2] = b;
      }
    }
  }
  final n = cw * ch;
  final mean = lumaSum / n;
  return (mean: mean, stdDev: sqrt(max(0.0, lumaSqSum / n - mean * mean)));
}

/// YOLOv8 আউটপুট [4+classes, anchors] (row-major) → letterbox সরিয়ে ফ্রেম-অনুপাতের বক্স, NMS সহ।
List<Recognition> decodeYoloOutput({
  required Float32List output,
  required int numClasses,
  required int numAnchors,
  required List<String> labels,
  required LetterboxGeometry geometry,
  required double threshold,
}) {
  final classes = min(numClasses, labels.length);
  final candidates = <Recognition>[];

  for (var i = 0; i < numAnchors; i++) {
    var maxScore = 0.0;
    var maxClass = -1;
    for (var c = 0; c < classes; c++) {
      final score = output[(4 + c) * numAnchors + i];
      if (score > maxScore) {
        maxScore = score;
        maxClass = c;
      }
    }
    if (maxClass < 0 || maxScore < threshold) continue;

    var cx = output[i];
    var cy = output[numAnchors + i];
    var bw = output[2 * numAnchors + i];
    var bh = output[3 * numAnchors + i];
    // মডেল পিক্সেল-স্পেসে (0..S) আউটপুট দিলে 0..1-এ আনা
    if (cx > 1.5 || cy > 1.5 || bw > 1.5 || bh > 1.5) {
      final s = geometry.inputSize.toDouble();
      cx /= s;
      cy /= s;
      bw /= s;
      bh /= s;
    }

    final rect = geometry.modelToFrame(cx, cy, bw, bh);
    if (rect.width <= 0 || rect.height <= 0) continue;
    candidates.add(Recognition(
      label: labels[maxClass],
      score: maxScore,
      x: rect.left,
      y: rect.top,
      w: rect.width,
      h: rect.height,
    ));
  }
  return applyNms(candidates, kNmsIouThreshold)
      .take(kMaxDetectionsPerFrame)
      .toList();
}

/// Non-Maximum Suppression: একই হ্যাজার্ডের ওভারল্যাপিং বক্স বাদ।
List<Recognition> applyNms(List<Recognition> boxes, double iouThreshold) {
  boxes.sort((a, b) => b.score.compareTo(a.score));
  final result = <Recognition>[];
  for (final box in boxes) {
    if (result.every((kept) => _iou(box, kept) <= iouThreshold)) {
      result.add(box);
    }
  }
  return result;
}

double _iou(Recognition a, Recognition b) {
  final x1 = max(a.x, b.x);
  final y1 = max(a.y, b.y);
  final x2 = min(a.x + a.w, b.x + b.w);
  final y2 = min(a.y + a.h, b.y + b.h);
  final intersection = max(0.0, x2 - x1) * max(0.0, y2 - y1);
  final union = a.w * a.h + b.w * b.h - intersection;
  return union > 0 ? intersection / union : 0.0;
}

/// ফ্রেম মডেলের জন্য অনুপযুক্ত হলে কারণ (ছোট লেবেল), না হলে null।
/// এই মডেল কালো ও একদম একরঙা ফ্রেমে ~0.46–0.6 "Severe Pothole" দেয়।
String? unusableFrameReason(FrameLightStats light) {
  if (light.mean < kMinFrameBrightness) return "Too dark / camera covered";
  if (light.stdDev < kMinFrameStdDev) {
    return "View too uniform / camera covered";
  }
  return null;
}
