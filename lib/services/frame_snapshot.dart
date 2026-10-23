import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../config/app_constants.dart';
import 'detector_worker.dart';

/// ক্যামেরা ফ্রেমকে upright JPEG-এ এনকোড (লম্বা দিক ≤ maxSide), আলাদা isolate-এ।
Future<Uint8List> encodeFrameJpegInBackground(RawFrame frame) =>
    Isolate.run(() => encodeFrameJpeg(frame));

Uint8List encodeFrameJpeg(
  RawFrame frame, {
  int maxSide = kPhotoMaxSide,
  int quality = kPhotoJpegQuality,
}) {
  final reader = FramePixelReader(
    frame,
    [for (final p in frame.planes) p.data.materialize().asUint8List()],
  );
  final srcW = reader.uprightWidth;
  final srcH = reader.uprightHeight;
  final scale = min(1.0, maxSide / max(srcW, srcH));
  final outW = max(1, (srcW * scale).round());
  final outH = max(1, (srcH * scale).round());

  final image = img.Image(width: outW, height: outH);
  for (var y = 0; y < outH; y++) {
    final v = min((y * srcH / outH).floor(), srcH - 1);
    for (var x = 0; x < outW; x++) {
      final rgb = reader.rgbAt(min((x * srcW / outW).floor(), srcW - 1), v);
      image.setPixelRgb(x, y, rgb >> 16, (rgb >> 8) & 0xff, rgb & 0xff);
    }
  }
  return img.encodeJpg(image, quality: quality);
}
