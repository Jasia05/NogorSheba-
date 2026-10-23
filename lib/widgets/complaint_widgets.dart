import 'dart:io';

import 'package:flutter/material.dart';

import 'remote_photo.dart';

import '../models/hazard_model.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

class StatusChip extends StatelessWidget {
  final ComplaintStatus status;
  final bool citizenView;

  const StatusChip({super.key, required this.status, this.citizenView = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.color.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, color: status.color, size: 12),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              citizenView ? status.citizenLabel : status.shortLabel,
              style: TextStyle(
                  color: status.color,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class AiVerifiedBadge extends StatelessWidget {
  final double confidence;
  const AiVerifiedBadge({super.key, required this.confidence});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: confidence > 0
            ? AppPalette.strongSuccess
            : AppPalette.strongWarning,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(confidence > 0 ? Icons.verified : Icons.help_outline_rounded,
              color: pal.onStrong, size: 12),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              confidence > 0
                  ? tr.aiVerified(num0((confidence * 100).round()))
                  : tr.manualReview,
              style: TextStyle(
                  color: pal.onStrong,
                  fontSize: 12,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class SeverityIndicator extends StatelessWidget {
  final int severity;
  const SeverityIndicator({super.key, required this.severity});

  /// severity-র রঙ (থিম অনুযায়ী, লেখা হিসেবেও পড়ার মতো)।
  static Color colorFor(int severity) => severityColor(severity);

  @override
  Widget build(BuildContext context) {
    final color = colorFor(severity);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Container(
            width: 6,
            height: 10,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              color: i <= severity ? color : pal.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: 4),
        Text(severity > 0 ? tr.severityOutOf(num0(severity)) : tr.sevUnrated,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

/// রিপোর্টের ছবি থাকলে ছবি, না থাকলে hazard type আইকন।
class ComplaintThumbnail extends StatelessWidget {
  final String? photoPath;

  /// লোকাল ফাইল না থাকলে (অন্য ডিভাইসের রিপোর্ট) সার্ভারের ছবি।
  final String? photoUrl;
  final IconData fallbackIcon;
  final double size;
  final double? width; // null হলে square (size x size)

  const ComplaintThumbnail({
    super.key,
    required this.photoPath,
    this.photoUrl,
    required this.fallbackIcon,
    this.size = 64,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final path = photoPath;
    final url = photoUrl;
    final icon = Icon(fallbackIcon,
        color: pal.primary.withValues(alpha: 0.6), size: size * 0.5);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: width ?? size,
        height: size,
        color: pal.surfaceAlt,
        child: path != null && File(path).existsSync()
            ? Image.file(File(path), fit: BoxFit.cover)
            : url != null
                ? RemotePhoto(url, error: icon)
                : icon,
      ),
    );
  }
}
