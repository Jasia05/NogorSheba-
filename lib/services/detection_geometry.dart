import 'dart:math';
import 'dart:ui' show Rect, Size;

import 'package:flutter/services.dart' show DeviceOrientation;

/// Android-এ ক্যামেরা ফ্রেম sensor orientation-এ আসে (সাধারণত landscape)।
/// ফ্রেমকে স্ক্রিনের সাথে সোজা (upright) করতে কত ডিগ্রি clockwise ঘোরাতে হবে।
/// iOS-এ camera plugin নিজেই ফ্রেম ঘুরিয়ে দেয়, তাই সেখানে 0 ব্যবহার করুন।
int frameRotationDegrees({
  required int sensorOrientation,
  required DeviceOrientation deviceOrientation,
  required bool isFrontCamera,
}) {
  const deviceDegrees = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };
  final d = deviceDegrees[deviceOrientation]!;
  return isFrontCamera
      ? (sensorOrientation + d) % 360
      : (sensorOrientation - d + 360) % 360;
}

/// Upright ফ্রেমকে aspect ratio বজায় রেখে বর্গাকার মডেল ইনপুটে বসানো (YOLO letterbox)।
/// ছবি মাঝখানে থাকে, দুই পাশে/উপর-নিচে padding।
class LetterboxGeometry {
  /// Upright (ঘোরানোর পরের) ফ্রেমের মাপ।
  final int frameWidth;
  final int frameHeight;
  final int inputSize;

  late final double _scale =
      min(inputSize / frameWidth, inputSize / frameHeight);
  late final int contentWidth =
      (frameWidth * _scale).round().clamp(1, inputSize);
  late final int contentHeight =
      (frameHeight * _scale).round().clamp(1, inputSize);
  late final int padX = (inputSize - contentWidth) ~/ 2;
  late final int padY = (inputSize - contentHeight) ~/ 2;

  LetterboxGeometry({
    required this.frameWidth,
    required this.frameHeight,
    required this.inputSize,
  });

  bool matches(int width, int height, int size) =>
      width == frameWidth && height == frameHeight && size == inputSize;

  /// মডেল আউটপুটের বক্স (center-x, center-y, w, h; ইনপুট বর্গের 0..1 অনুপাতে)
  /// → upright ফ্রেমের 0..1 অনুপাতের Rect (padding বাদ দিয়ে, clamp করা)।
  Rect modelToFrame(double cx, double cy, double w, double h) {
    final s = inputSize.toDouble();
    double fx(double v) => ((v * s - padX) / contentWidth).clamp(0.0, 1.0);
    double fy(double v) => ((v * s - padY) / contentHeight).clamp(0.0, 1.0);
    return Rect.fromLTRB(
      fx(cx - w / 2),
      fy(cy - h / 2),
      fx(cx + w / 2),
      fy(cy + h / 2),
    );
  }
}

/// Upright ফ্রেমের 0..1 অনুপাতের Rect → রেন্ডার করা CameraPreview-এর পিক্সেল Rect।
/// প্রিভিউ একই দৃশ্য BoxFit.cover-এর মতো দেখায় ধরে নেওয়া হয়
/// (aspect ratio এক হলে এটা সরাসরি scale)।
Rect frameToPreview(Rect normalized, Size frameSize, Size previewSize) {
  final scale = max(previewSize.width / frameSize.width,
      previewSize.height / frameSize.height);
  final drawnW = frameSize.width * scale;
  final drawnH = frameSize.height * scale;
  final offsetX = (previewSize.width - drawnW) / 2;
  final offsetY = (previewSize.height - drawnH) / 2;
  return Rect.fromLTRB(
    offsetX + normalized.left * drawnW,
    offsetY + normalized.top * drawnH,
    offsetX + normalized.right * drawnW,
    offsetY + normalized.bottom * drawnH,
  );
}
