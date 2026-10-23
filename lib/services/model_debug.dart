import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../config/app_constants.dart';
import 'tflite_service.dart';

/// মডেলের ইনপুট টেনসর (0..1 RGB) → 8-bit PNG; Documents-এ সেভ করে path ফেরত দেয়।
/// tools/compare_inference.py --app-input দিয়ে Python-এ হুবহু একই ইনপুট চালানো যায়।
Future<String> saveModelInputPng(Float32List input, int size,
    {bool channelsFirst = true, String name = 'model_input'}) async {
  final png = await Isolate.run(
      () => _encodeInputPng(input, size, channelsFirst: channelsFirst));
  final docs = await getApplicationDocumentsDirectory();
  final file =
      File('${docs.path}/${name}_${DateTime.now().millisecondsSinceEpoch}.png');
  await file.writeAsBytes(png, flush: true);
  return file.path;
}

Uint8List _encodeInputPng(Float32List f, int size,
    {required bool channelsFirst}) {
  final area = size * size;
  final image = img.Image(width: size, height: size);
  int c(double v) => (v * 255).round().clamp(0, 255);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final i = y * size + x;
      if (channelsFirst) {
        image.setPixelRgb(x, y, c(f[i]), c(f[area + i]), c(f[2 * area + i]));
      } else {
        image.setPixelRgb(x, y, c(f[i * 3]), c(f[i * 3 + 1]), c(f[i * 3 + 2]));
      }
    }
  }
  return img.encodePng(image);
}

class SelfTestReport {
  final DetectionOutput rgba;
  final DetectionOutput bgra;
  final String? inputPngPath;

  SelfTestReport(this.rgba, this.bgra, this.inputPngPath);

  /// RGBA ও BGRA পথে ফলাফল হুবহু এক হলে রং-ক্রম ঠিক আছে।
  bool get colorPathsMatch =>
      formatDetections(rgba.recognitions) ==
      formatDetections(bgra.recognitions);

  String get summary => [
        "Self-test on $kSelfTestImageAsset (threshold $kSelfTestThreshold)",
        "frame ${rgba.frameWidth}×${rgba.frameHeight} · inference "
            "${rgba.inferenceMs.toStringAsFixed(1)} ms",
        "RGBA path:",
        formatDetections(rgba.recognitions),
        "BGRA path (iOS camera byte order):",
        formatDetections(bgra.recognitions),
        colorPathsMatch
            ? "✓ RGBA and BGRA give identical results (colour order OK)"
            : "✗ RGBA and BGRA differ — colour conversion bug",
        if (inputPngPath != null) "Model input saved: $inputPngPath",
      ].join('\n');
}

/// tools/compare_inference.py-র মতো একই ফরম্যাট, তুলনা সহজ করতে।
String formatDetections(List<Recognition> recs) => recs.isEmpty
    ? "  no detections"
    : recs
        .map((r) => "  ${r.label.padRight(18)} ${r.score.toStringAsFixed(3)}  "
            "box(norm xyxy)=(${r.x.toStringAsFixed(3)}, ${r.y.toStringAsFixed(3)}, "
            "${(r.x + r.w).toStringAsFixed(3)}, ${(r.y + r.h).toStringAsFixed(3)})")
        .join('\n');

/// বান্ডেল করা পরিচিত ছবিতে মডেল চালানো, লাইভ ক্যামেরার একই worker পথে।
/// একবার RGBA হিসেবে, একবার iOS ক্যামেরার মতো BGRA বাইট-ক্রমে।
Future<SelfTestReport> runModelSelfTest() async {
  final tflite = TFLiteService();
  await tflite.loadModel();
  if (!tflite.isModelLoaded) {
    throw StateError("Model not loaded: ${tflite.loadError}");
  }
  final bytes =
      (await rootBundle.load(kSelfTestImageAsset)).buffer.asUint8List();
  final decoded = await tflite.decodeImageForModel(bytes);
  if (decoded == null) throw StateError("Couldn't decode test image");
  final rgbaBytes = decoded.planes.single.data.materialize().asUint8List();

  RawFrame frame(FrameFormat format, Uint8List data) => RawFrame(
        format: format,
        width: decoded.width,
        height: decoded.height,
        rotationDegrees: 0,
        planes: [
          RawPlane(data, bytesPerRow: decoded.width * 4, bytesPerPixel: 4)
        ],
      );

  final bgraBytes = Uint8List.fromList(rgbaBytes);
  for (var i = 0; i < bgraBytes.length; i += 4) {
    bgraBytes[i] = rgbaBytes[i + 2]; // B
    bgraBytes[i + 2] = rgbaBytes[i]; // R
  }

  final rgba = (await tflite.detectFrame(frame(FrameFormat.rgba8888, rgbaBytes),
      threshold: kSelfTestThreshold,
      captureInput: true,
      skipUnusableFrames: false))!;
  final bgra = (await tflite.detectFrame(frame(FrameFormat.bgra8888, bgraBytes),
      threshold: kSelfTestThreshold, skipUnusableFrames: false))!;

  String? pngPath;
  final input = rgba.capturedInput?.materialize().asFloat32List();
  if (input != null) {
    pngPath = await saveModelInputPng(input, tflite.inputSize!,
        channelsFirst: tflite.inputChannelsFirst, name: 'selftest_input');
  }
  final report = SelfTestReport(rgba, bgra, pngPath);
  debugPrint("🧪 ${report.summary}");
  return report;
}
