import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../config/app_constants.dart';
import '../config/platform_features.dart';
import '../models/hazard_model.dart';
import 'detector_worker.dart';
import '../l10n/l10n.dart';

export 'detector_worker.dart'
    show Recognition, DetectionOutput, RawFrame, RawPlane, FrameFormat;

/// অ্যাপ-জুড়ে একটি মডেল। Inference হয় আলাদা worker isolate-এ (UI thread-এ নয়)।
/// Delegate ক্রম: Android GPU → NNAPI → CPU, iOS Metal → CPU।
class TFLiteService {
  static final TFLiteService _instance = TFLiteService._internal();
  factory TFLiteService() => _instance;
  TFLiteService._internal();

  static const _modelAsset = 'assets/models/road_hazard_model.tflite';
  static const _labelsAsset = 'assets/models/labels.txt';

  Interpreter? _interpreter;
  DetectorWorker? _worker;
  ModelSpec? _spec;
  List<String> _labels = [];
  String _delegateName = 'none';
  String? _loadError;
  Future<void>? _loading;

  bool get isModelLoaded => _interpreter != null && (_worker?.isAlive ?? false);
  List<String> get labels => _labels;

  /// যে delegate-এ মডেল চলছে (যেমন "GPU", "NNAPI", "CPU ×4 + XNNPACK")।
  String get delegateName => _delegateName;
  String? get loadError => _loadError;

  Future<void> loadModel() => _loading ??= _load();

  /// আগের চেষ্টা ব্যর্থ হলে আবার লোড (UI-র "Retry")।
  Future<void> retryLoad() {
    if (isModelLoaded) return Future.value();
    if (_worker != null && !_worker!.isAlive) {
      // worker মারা গেছে: সব নতুন করে (পুরোনো interpreter আর ব্যবহার হবে না)
      _worker = null;
      _interpreter = null;
      _loading = null;
    }
    _loadError = null;
    return loadModel();
  }

  Future<void> _load() async {
    // ডেস্কটপে TFLite-এর নেটিভ লাইব্রেরি নেই — ডিটেকশন শুধু ফোনে
    if (!PlatformFeatures.onDeviceAi) {
      _loadError = tr.phoneOnlyTitle;
      return;
    }
    try {
      _labels = await _loadLabels();
      final worker = _worker ??= await DetectorWorker.spawn();

      final failures = <String>[];
      for (final candidate in _delegateCandidates()) {
        final error = await _tryDelegate(candidate, worker);
        if (error == null) return;
        failures.add("${candidate.name}: $error");
        debugPrint("⚠️ TFLite delegate ${candidate.name} failed: $error");
      }
      _loadError = "${tr.modelCantRun}\n${failures.join('\n')}";
    } catch (e) {
      _loadError = tr.modelLoadError('$e');
    } finally {
      if (_interpreter == null) {
        debugPrint("❌ ${_loadError ?? 'Model not loaded'}");
        // ব্যর্থ হলে পরের loadModel()/retryLoad() আবার চেষ্টা করবে
        _loading = null;
      }
    }
  }

  Future<List<String>> _loadLabels() async {
    // ক্রম অবশ্যই ট্রেনিং data.yaml-এর সাথে মিলতে হবে (দেখুন kModelLabelToHazardType)
    final labelsData = await rootBundle.loadString(_labelsAsset);
    final labels = labelsData
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final unknown =
        labels.where((l) => hazardTypeFromModelLabel(l) == null).toList();
    if (unknown.isNotEmpty) {
      debugPrint(
          "⚠️ labels.txt-এ অজানা লেবেল (HazardType-এ ম্যাপ নেই): $unknown");
    }
    return labels;
  }

  /// একটি delegate-এ মডেল চালানোর সম্পূর্ণ স্বাধীন চেষ্টা: নতুন model bytes,
  /// নতুন InterpreterOptions, নতুন Interpreter। allocateTensors() ও শূন্য ইনপুটে
  /// একটি warm-up inference (worker isolate-এ) — সমস্যা থাকলে এখানেই ধরা পড়ে,
  /// লাইভ স্ট্রিমের মাঝে নয়। সফল হলে null, না হলে error বার্তা।
  Future<String?> _tryDelegate(
      _DelegateCandidate candidate, DetectorWorker worker) async {
    final modelBytes =
        (await rootBundle.load(_modelAsset)).buffer.asUint8List();
    final options = InterpreterOptions();
    Delegate? delegate;
    Interpreter? interpreter;
    try {
      delegate = candidate.configure(options);
      interpreter = Interpreter.fromBuffer(modelBytes, options: options);
      interpreter.allocateTensors();
      final spec = ModelSpec.fromInterpreter(interpreter);
      if (spec.numClasses != _labels.length) {
        debugPrint("⚠️ মডেলে ${spec.numClasses}টি ক্লাস, labels.txt-এ "
            "${_labels.length}টি লেবেল");
      }
      final warmUpMs = await worker.attach(interpreter.address, spec, _labels);
      _interpreter = interpreter;
      // সফল চেষ্টার delegate ও options ইচ্ছা করেই মুক্ত করা হয় না: অ্যাপ চলাকালীন
      // interpreter এগুলো ব্যবহার করে (tflite_flutter GC-তে native মুক্ত করে না)।
      _spec = spec;
      _delegateName = candidate.name;
      _loadError = null;
      debugPrint("✅ TFLite delegate: ${candidate.name} "
          "(warm-up ${warmUpMs.toStringAsFixed(1)} ms, input "
          "${spec.inputSize}px, ${spec.numClasses} classes)");
      return null;
    } catch (e) {
      // এই চেষ্টার নিজস্ব জিনিসগুলোই মুক্ত করা (উল্টো ক্রমে); পরের চেষ্টা এগুলো
      // ব্যবহার করে না। Worker ব্যর্থ attach-এর পরে interpreter-এর রেফারেন্স রাখে না।
      for (final release in [
        () => interpreter?.close(),
        () => delegate?.delete(),
        options.delete,
      ]) {
        try {
          release();
        } catch (_) {}
      }
      return e.toString();
    }
  }

  List<_DelegateCandidate> _delegateCandidates() {
    final cpu = _DelegateCandidate('CPU ×$kCpuThreads', (o) {
      o.threads = kCpuThreads;
      return null;
    });
    if (kIsWeb) return [cpu];
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // LiteRT CPU-তে XNNPACK নিজে থেকেই চালু থাকে
        return [
          _DelegateCandidate('GPU', (o) {
            final d = GpuDelegateV2(
                options: GpuDelegateOptionsV2(isPrecisionLossAllowed: true));
            o.addDelegate(d);
            return d;
          }),
          _DelegateCandidate('NNAPI', (o) {
            o.useNnApiForAndroid = true;
            return null;
          }),
          cpu,
        ];
      case TargetPlatform.iOS:
        return [
          // Metal per-channel int8 quantized মডেল চালাতে পারে না
          if (!kModelIsInt8Quantized)
            _DelegateCandidate('Metal', (o) {
              final d = GpuDelegate();
              o.addDelegate(d);
              return d;
            }),
          _DelegateCandidate('CPU ×$kCpuThreads + XNNPACK', (o) {
            o.threads = kCpuThreads;
            final d = XNNPackDelegate(
                options: XNNPackDelegateOptions(numThreads: kCpuThreads));
            o.addDelegate(d);
            return d;
          }),
          cpu,
        ];
      default:
        return [cpu];
    }
  }

  /// লাইভ ক্যামেরা ফ্রেমে ডিটেকশন। মডেল লোড না হলে null।
  Future<DetectionOutput?> detectFrame(
    RawFrame frame, {
    double threshold = kDefaultConfidenceThreshold,
    bool captureInput = false,
    bool skipUnusableFrames = true,
  }) async {
    final worker = _worker;
    if (!isModelLoaded || worker == null) return null;
    final out = await worker
        .detect(frame, threshold,
            captureInput: captureInput, skipUnusableFrames: skipUnusableFrames)
        .timeout(kDetectTimeout);
    if (out.skippedReason == null && out.inferenceMs > 0) {
      stats.record(out.inferenceMs);
    }
    return out;
  }

  /// এই ফোনে মাপা inference সময় (About the AI স্ক্রিনে দেখায়)।
  final InferenceStats stats = InferenceStats();

  /// মডেলের বর্গাকার ইনপুটের মাপ (px) ও লেআউট; লোড না হলে null।
  int? get inputSize => _spec?.inputSize;
  bool get inputChannelsFirst => _spec?.channelsFirst ?? true;

  /// শেষবার মডেলে দেওয়া ইনপুট (ডিবাগ PNG-র জন্য)।
  Future<Float32List?> lastModelInput() async {
    final worker = _worker;
    if (!isModelLoaded || worker == null) return null;
    return worker.lastInput();
  }

  /// এনকোড করা ছবি → upright RGBA RawFrame (ডিটেকশনের মতোই ডিকোড)।
  Future<RawFrame?> decodeImageForModel(Uint8List bytes) async {
    final spec = _spec;
    if (spec == null) return null;
    return _decodeToRgba(bytes, spec.inputSize);
  }

  /// CameraImage → worker-এ পাঠানোর RawFrame (plane bytes কপি হয়)।
  static RawFrame rawFrameFromCameraImage(
      CameraImage image, int rotationDegrees) {
    final FrameFormat format;
    switch (image.format.group) {
      case ImageFormatGroup.bgra8888:
        format = FrameFormat.bgra8888;
      case ImageFormatGroup.yuv420:
      case ImageFormatGroup.nv21:
        format = FrameFormat.yuv420;
      default:
        throw UnsupportedError(
            'Unsupported camera format ${image.format.group}');
    }
    return RawFrame(
      format: format,
      width: image.width,
      height: image.height,
      rotationDegrees: rotationDegrees,
      planes: [
        for (final p in image.planes)
          RawPlane(p.bytes,
              bytesPerRow: p.bytesPerRow, bytesPerPixel: p.bytesPerPixel),
      ],
    );
  }

  /// এনকোড করা ছবিতে (ক্যামেরা ক্যাপচার/গ্যালারি) ডিটেকশন।
  Future<DetectionOutput?> detectImageBytes(
    Uint8List bytes, {
    double threshold = kDefaultConfidenceThreshold,
  }) async {
    final spec = _spec;
    if (!isModelLoaded || spec == null) return null;
    try {
      final frame = await _decodeToRgba(bytes, spec.inputSize);
      return await detectFrame(frame, threshold: threshold);
    } catch (e) {
      debugPrint("Error running inference on image bytes: $e");
      return null;
    }
  }

  Future<List<Recognition>> runInferenceOnImageBytes(
    Uint8List bytes, {
    double threshold = kDefaultConfidenceThreshold,
  }) async =>
      (await detectImageBytes(bytes, threshold: threshold))?.recognitions ??
      const [];

  /// Aspect ratio বজায় রেখে লম্বা দিক ≤ inputSize করে ডিকোড (letterbox worker-এ হয়)।
  static Future<RawFrame> _decodeToRgba(Uint8List bytes, int inputSize) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    final longSide = max(descriptor.width, descriptor.height);
    final scale = longSide > inputSize ? inputSize / longSide : 1.0;
    final codec = await descriptor.instantiateCodec(
      targetWidth: max(1, (descriptor.width * scale).round()),
      targetHeight: max(1, (descriptor.height * scale).round()),
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) throw StateError('Image decode failed');
        return RawFrame(
          format: FrameFormat.rgba8888,
          width: image.width,
          height: image.height,
          rotationDegrees: 0,
          planes: [
            RawPlane(data.buffer.asUint8List(),
                bytesPerRow: image.width * 4, bytesPerPixel: 4),
          ],
        );
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
    }
  }
}

class _DelegateCandidate {
  final String name;

  /// options-এ delegate যোগ করে; ব্যর্থ হলে মুছতে delegate ফেরত দেয়।
  final Delegate? Function(InterpreterOptions options) configure;

  _DelegateCandidate(this.name, this.configure);
}

/// এই সেশনে মাপা inference সময়ের হিসাব (শেষ [window]টি ফ্রেম)।
class InferenceStats {
  InferenceStats({this.window = 300});
  final int window;
  final List<double> _ms = [];
  int total = 0;

  void record(double ms) {
    total++;
    _ms.add(ms);
    if (_ms.length > window) _ms.removeAt(0);
  }

  int get count => _ms.length;
  double? get average =>
      _ms.isEmpty ? null : _ms.reduce((a, b) => a + b) / _ms.length;

  /// [p] শতাংশের মান (যেমন 95)।
  double? percentile(double p) {
    if (_ms.isEmpty) return null;
    final sorted = [..._ms]..sort();
    final i = ((p / 100) * (sorted.length - 1)).round();
    return sorted[i];
  }

  double? get min => _ms.isEmpty ? null : _ms.reduce((a, b) => a < b ? a : b);
  double? get max => _ms.isEmpty ? null : _ms.reduce((a, b) => a > b ? a : b);
}
