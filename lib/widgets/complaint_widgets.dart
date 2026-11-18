import 'dart:io';

import 'package:flutter/material.dart';

import 'remote_photo.dart';

// অবস্থার চিপ ও গুরুত্বের ব্যাজ এখন ডিজাইন সিস্টেমে (আগের import-গুলো চালু থাকে)
export 'ui/status_badges.dart' show StatusChip, SeverityBadge, StatusTone;

import '../l10n/l10n.dart';
import '../config/app_theme.dart';
import '../config/design_tokens.dart';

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
      borderRadius: Radii.mdAll,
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
