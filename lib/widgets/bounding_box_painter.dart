import 'package:flutter/material.dart';

class BoundingBoxPainter extends CustomPainter {
  final Rect boxRect;
  final String label;
  final double confidence;
  final int severity;
  final Color boxColor;

  BoundingBoxPainter({
    required this.boxRect,
    required this.label,
    required this.confidence,
    required this.severity,
    required this.boxColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Draw Bounding Box
    final paint = Paint()
      ..color = boxColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;

    canvas.drawRRect(
      RRect.fromRectAndRadius(boxRect, const Radius.circular(8)),
      paint,
    );

    // 2. Draw Top Tag Background (rounded top corners only)
    final tagPaint = Paint()
      ..color = boxColor
      ..style = PaintingStyle.fill;

    const tagHeight = 28.0;
    final tagRect = Rect.fromLTWH(
      boxRect.left,
      boxRect.top - tagHeight,
      boxRect.width,
      tagHeight,
    );

    canvas.drawRRect(
      RRect.fromRectAndCorners(
        tagRect,
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      ),
      tagPaint,
    );

    // 3. Draw Text (Class + Confidence + Severity)
    final textSpan = TextSpan(
      text: " ⚠️ $label (${(confidence * 100).toInt()}%) | Sev: $severity/5",
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );

    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout(maxWidth: boxRect.width);
    textPainter.paint(
      canvas,
      Offset(boxRect.left + 2, boxRect.top - tagHeight + 6),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
