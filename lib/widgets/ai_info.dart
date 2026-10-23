import 'package:flutter/material.dart';

import '../config/app_constants.dart';
import '../screens/about_ai_screen.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// রিপোর্টে সংরক্ষিত মডেল সংস্করণের ছোট রূপ।
String shortModelVersion(String? v) =>
    v == null ? tr.unknownModel : (v == kModelVersion ? kModelShortVersion : v);

/// "🤖 AI 87% · model v2 · 2026-10-19 ⓘ" — চাপলে "About the AI"।
class AiInfoLine extends StatelessWidget {
  /// null = AI কিছু পায়নি।
  final double? confidence;
  final String? modelVersion;
  const AiInfoLine(
      {super.key, required this.confidence, required this.modelVersion});

  @override
  Widget build(BuildContext context) {
    final c = confidence;
    return InkWell(
      onTap: () => AboutAiScreen.open(context),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(Icons.smart_toy_outlined, size: 16, color: pal.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              [
                c == null || c == 0
                    ? tr.aiNoHazard
                    : tr.aiConfidence(num0((c * 100).round())),
                tr.modelLabel(shortModelVersion(modelVersion))
              ].join(' · '),
              style: TextStyle(color: pal.textMuted, fontSize: 12),
            ),
          ),
          Icon(Icons.info_outline_rounded, size: 16, color: pal.primary),
        ]),
      ),
    );
  }
}
