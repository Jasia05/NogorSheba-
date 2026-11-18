import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../config/design_tokens.dart';
import '../../l10n/l10n.dart';
import '../../models/hazard_model.dart';
import '../../services/severity.dart';

/// অবস্থার অর্থবহ রঙ — সব স্ক্রিনে একই:
/// লাল = জরুরি, কমলা = অপেক্ষমাণ, নীল = কাজ চলছে, সবুজ = সমাধান, ধূসর = বাতিল।
enum StatusTone { urgent, pending, inProgress, resolved, rejected }

extension StatusToneStyle on StatusTone {
  /// লেখা/আইকনের রঙ (থিম অনুযায়ী, পটভূমি ও হালকা জমিনে ≥ 4.5:1)।
  Color get color => switch (this) {
        StatusTone.urgent => pal.urgent,
        StatusTone.pending => pal.pending,
        StatusTone.inProgress => pal.inProgress,
        StatusTone.resolved => pal.resolved,
        StatusTone.rejected => pal.rejected,
      };

  /// গাঢ় জমিন (সাদা লেখার নিচে — ম্যাপ মার্কার, ব্যানার), দুই মোডে একই।
  Color get strong => switch (this) {
        StatusTone.urgent => AppPalette.strongDanger,
        StatusTone.pending => AppPalette.strongWarning,
        StatusTone.inProgress => AppPalette.strongInfo,
        StatusTone.resolved => AppPalette.strongSuccess,
        StatusTone.rejected => AppPalette.strongNeutral,
      };

  IconData get icon => switch (this) {
        StatusTone.urgent => Icons.priority_high_rounded,
        StatusTone.pending => Icons.hourglass_top_rounded,
        StatusTone.inProgress => Icons.engineering_rounded,
        StatusTone.resolved => Icons.check_circle_rounded,
        StatusTone.rejected => Icons.block_rounded,
      };
}

extension ComplaintStatusTone on ComplaintStatus {
  StatusTone get tone => switch (this) {
        ComplaintStatus.pending => StatusTone.pending,
        ComplaintStatus.inProgress => StatusTone.inProgress,
        ComplaintStatus.repaired => StatusTone.resolved,
      };
}

/// অবস্থার চিপ: আইকন + লেখা, অবস্থার রঙে (রঙ একা কখনো অর্থ বহন করে না)।
class StatusChip extends StatelessWidget {
  final StatusTone tone;
  final String label;
  final IconData? icon;

  StatusChip(
      {super.key, required ComplaintStatus status, bool citizenView = false})
      : tone = status.tone,
        label = citizenView ? status.citizenLabel : status.shortLabel,
        icon = status.icon;

  /// যেকোনো অবস্থার জন্য (যেমন "বাতিল", "আবার খোলা", "জরুরি")।
  const StatusChip.tone(
      {super.key, required this.tone, required this.label, this.icon});

  @override
  Widget build(BuildContext context) {
    final c = tone.color;
    return Semantics(
      label: tr.statusA11y(label),
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(
            horizontal: Space.md, vertical: Space.xs),
        decoration: BoxDecoration(
          color: pal.tint(c, 0.15),
          borderRadius: Radii.pillAll,
          border: Border.all(color: c.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon ?? tone.icon, color: c, size: Sizes.iconSm),
            const SizedBox(width: Space.xs + 2),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: c,
                      fontSize: TypeScale.labelSm,
                      fontWeight: FontWeight.w600,
                      height: TypeScale.titleHeight)),
            ),
          ],
        ),
      ),
    );
  }
}

/// গুরুত্বের ব্যাজ: পাঁচ ঘরের মাপকাঠি + শব্দ ও সংখ্যা ("বেশি · ৪/৫")।
class SeverityBadge extends StatelessWidget {
  final int severity;
  const SeverityBadge({super.key, required this.severity});

  @override
  Widget build(BuildContext context) {
    final s = severity.clamp(0, 5);
    final color = severityColor(s);
    final word = severityLevelName(s);
    return Semantics(
      label: s > 0 ? tr.severityA11y(word, num0(s)) : word,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Container(
              width: 7,
              height: 8.0 + i * 2,
              margin: const EdgeInsets.only(right: 2),
              decoration: BoxDecoration(
                color: i <= s ? color : pal.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          const SizedBox(width: Space.sm - 2),
          Flexible(
            child: Text(s > 0 ? tr.severityBadge(word, num0(s)) : word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: color,
                    fontSize: TypeScale.labelSm,
                    fontWeight: FontWeight.w600,
                    height: TypeScale.titleHeight)),
          ),
        ],
      ),
    );
  }
}
