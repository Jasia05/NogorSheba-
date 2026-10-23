import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'remote_photo.dart';

import '../models/hazard_model.dart';
import '../config/app_theme.dart';

/// ছবির উপর AI-র বক্স ও লেবেল (ছবির 0..1 অনুপাতে)। ছবি পুরোটা দেখায় (কাটে না),
/// তাই বক্স ঠিক জায়গায় বসে। [highlight] = প্রধান ডিটেকশন (মোটা বক্স)।
class PhotoWithDetections extends StatelessWidget {
  final String? path;
  final String? url;
  final List<AiDetection> detections;
  final AiDetection? highlight;

  /// ছবির মাপ জানা থাকলে দিন (না দিলে ফাইল থেকে পড়া হয়)।
  final Size? imageSize;
  final double maxHeight;

  const PhotoWithDetections({
    super.key,
    this.path,
    this.url,
    this.detections = const [],
    this.highlight,
    this.imageSize,
    this.maxHeight = 320,
  });

  static Future<Size?> _readSize(String path) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(
          await File(path).readAsBytes());
      final d = await ui.ImageDescriptor.encoded(buffer);
      final size = Size(d.width.toDouble(), d.height.toDouble());
      d.dispose();
      buffer.dispose();
      return size;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = path;
    if ((p == null || !File(p).existsSync()) && url == null) {
      return const SizedBox.shrink();
    }
    if (imageSize != null || p == null || !File(p).existsSync()) {
      return _build(imageSize ?? const Size(4, 3));
    }
    return FutureBuilder<Size?>(
      future: _readSize(p),
      builder: (_, snap) => _build(snap.data ?? const Size(4, 3)),
    );
  }

  Widget _build(Size size) {
    final p = path;
    final image = p != null && File(p).existsSync()
        ? Image.file(File(p), fit: BoxFit.fill)
        : RemotePhoto(url!, fit: BoxFit.fill);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Center(
        child: AspectRatio(
          aspectRatio: size.width / size.height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LayoutBuilder(builder: (context, c) {
              return Stack(fit: StackFit.expand, children: [
                image,
                for (final d in detections) _box(d, c.biggest, d == highlight),
              ]);
            }),
          ),
        ),
      ),
    );
  }

  Widget _box(AiDetection d, Size area, bool main) {
    final color = colorForModelLabel(d.label);
    return Positioned(
      left: d.x * area.width,
      top: d.y * area.height,
      width: d.w * area.width,
      height: d.h * area.height,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: color, width: main ? 3 : 1.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: Text(
              "${hazardTypeFromModelLabel(d.label)?.label ?? d.label} ${(d.score * 100).round()}%",
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                  color: pal.text, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}

/// মডেল লেবেল অনুযায়ী বক্সের রং (ড্যাশক্যামের সাথে মিল রেখে)।
Color colorForModelLabel(String label) =>
    switch (hazardTypeFromModelLabel(label)) {
      HazardType.severePothole => pal.danger,
      HazardType.openManhole => pal.warning,
      HazardType.waterloggedRoad => pal.info,
      HazardType.roadCrack => pal.caution,
      HazardType.unknown || null => pal.textMuted,
    };
