import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../config/app_constants.dart';
import '../config/platform_features.dart';

/// ঝাপসা করার জায়গা — ছবির 0..1 অনুপাতে। [auto] = নিজে থেকে পাওয়া মুখ
/// (ব্যবহারকারী সরাতে পারেন না)।
class BlurRegion {
  final double x, y, w, h;
  final bool auto;
  const BlurRegion(this.x, this.y, this.w, this.h, {this.auto = false});

  /// [kBlurPadding] বাড়িয়ে, ছবির ভেতরে রেখে।
  BlurRegion padded([double pad = kBlurPadding]) {
    final px = w * pad, py = h * pad;
    final l = max(0.0, x - px), t = max(0.0, y - py);
    final r = min(1.0, x + w + px), b = min(1.0, y + h + py);
    return BlurRegion(l, t, r - l, b - t, auto: auto);
  }

  @override
  String toString() =>
      'BlurRegion(${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}, '
      '${w.toStringAsFixed(2)}×${h.toStringAsFixed(2)}${auto ? ', auto' : ''})';
}

/// [jpeg]-এর [regions] অপরিবর্তনীয়ভাবে ঝাপসা: মোজাইক (বড় ব্লক) তারপর blur —
/// ফেরানো যায় না। বাকি ছবি অপরিবর্তিত। JPEG ফেরত দেয়।
Uint8List redactJpeg(Uint8List jpeg, List<BlurRegion> regions,
    {int quality = kPhotoJpegQuality}) {
  final image = img.decodeImage(jpeg);
  if (image == null) throw const FormatException('Unsupported image');
  for (final r in regions.map((r) => r.padded())) {
    final x = (r.x * image.width).floor().clamp(0, image.width - 1);
    final y = (r.y * image.height).floor().clamp(0, image.height - 1);
    final w = (r.w * image.width).ceil().clamp(1, image.width - x);
    final h = (r.h * image.height).ceil().clamp(1, image.height - y);
    final block = max(4, max(w, h) ~/ kBlurBlocks);
    var patch = img.copyCrop(image, x: x, y: y, width: w, height: h);
    patch = img.copyResize(patch,
        width: max(1, w ~/ block),
        height: max(1, h ~/ block),
        interpolation: img.Interpolation.average);
    patch = img.copyResize(patch,
        width: w, height: h, interpolation: img.Interpolation.nearest);
    patch = img.gaussianBlur(patch, radius: max(2, block ~/ 2));
    img.compositeImage(image, patch, dstX: x, dstY: y);
  }
  return img.encodeJpg(image, quality: quality);
}

/// [redactJpeg] আলাদা isolate-এ (top-level, State ধরে না)।
Future<Uint8List> redactInBackground(
        Uint8List jpeg, List<BlurRegion> regions) =>
    Isolate.run(() => redactJpeg(jpeg, regions));

/// ছবিতে মুখ খোঁজা (Google ML Kit, সম্পূর্ণ ফোনে, অফলাইনে)। না পারলে null
/// (যেমন টেস্টে বা পুরোনো ফোনে) — তখন ব্যবহারকারীকে হাতে ঝাপসা করতে বলা হয়।
Future<List<BlurRegion>?> detectFaces(String path) async {
  // ML Kit শুধু ফোনে (ডেস্কটপে ছবি তোলাও বন্ধ)
  if (!PlatformFeatures.onDeviceAi) return null;
  final detector = FaceDetector(
      options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.accurate,
          minFaceSize: kMinFaceSize));
  try {
    final faces = await detector.processImage(InputImage.fromFilePath(path));
    if (faces.isEmpty) return const [];
    final size = await _imageSize(path);
    return [
      for (final f in faces)
        BlurRegion(
          f.boundingBox.left / size.width,
          f.boundingBox.top / size.height,
          f.boundingBox.width / size.width,
          f.boundingBox.height / size.height,
          auto: true,
        ),
    ];
  } catch (e) {
    debugPrint("⚠️ Face detection unavailable: $e");
    return null;
  } finally {
    await detector.close();
  }
}

Future<_ImgSize> _imageSize(String path) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(path);
  final d = await ui.ImageDescriptor.encoded(buffer);
  final size = _ImgSize(d.width.toDouble(), d.height.toDouble());
  d.dispose();
  buffer.dispose();
  return size;
}

/// ঝাপসা করা ছবি temp ফোল্ডারে লেখা; পথ ফেরত।
Future<String> writeRedactedTemp(
    String originalPath, List<BlurRegion> regions) async {
  final bytes = await File(originalPath).readAsBytes();
  final out =
      regions.isEmpty ? bytes : await redactInBackground(bytes, regions);
  final file = File('${(await getTemporaryDirectory()).path}/'
      'redacted_${DateTime.now().microsecondsSinceEpoch}.jpg');
  await file.writeAsBytes(out, flush: true);
  return file.path;
}

/// প্রমাণ/আপত্তির ছবির জন্য: মুখ খুঁজে ঝাপসা করে ফাইলটি জায়গাতেই বদলানো
/// (মূলটি থাকে না)। কয়টি মুখ ঝাপসা হলো (খোঁজা না গেলে null)।
Future<int?> autoBlurFacesInPlace(String path) async {
  final faces = await detectFaces(path);
  if (faces == null || faces.isEmpty) return faces?.length;
  final bytes = await File(path).readAsBytes();
  await File(path)
      .writeAsBytes(await redactInBackground(bytes, faces), flush: true);
  return faces.length;
}

class _ImgSize {
  final double width, height;
  const _ImgSize(this.width, this.height);
}
