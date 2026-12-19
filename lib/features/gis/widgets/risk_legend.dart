import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../state/app_settings.dart';
import '../models/gis_analysis.dart';
import '../services/risk_scoring_service.dart';

String decimal(num n, [String pattern = '0.##']) =>
    NumberFormat(pattern, appSettings.useBanglaDigits ? 'bn' : 'en').format(n);
String severity(int n) =>
    n > 0 && n <= 5 ? tr.severityShort(num0(n)) : tr.gisUnrated;
String zoneName(Zone z) => tr.gisZone(num0(z.area.number));
String factorName(Factor f) => switch (f) {
      Factor.average => tr.gisAverage,
      Factor.peak => tr.gisMaximum,
      Factor.density => tr.gisDensity,
      Factor.evidence => tr.gisEvidence
    };

extension RiskPresentation on RiskLevel {
  String get label => switch (this) {
        RiskLevel.low => tr.gisLow,
        RiskLevel.moderate => tr.gisModerate,
        RiskLevel.high => tr.gisHigh,
        RiskLevel.critical => tr.gisCritical,
        RiskLevel.insufficient => tr.gisUnknown
      };
  Color get color => switch (this) {
        RiskLevel.low => pal.success,
        RiskLevel.moderate => pal.caution,
        RiskLevel.high => pal.warning,
        RiskLevel.critical => pal.danger,
        RiskLevel.insufficient => pal.neutral
      };
  IconData get icon => switch (this) {
        RiskLevel.low => Icons.arrow_downward_rounded,
        RiskLevel.moderate => Icons.drag_handle_rounded,
        RiskLevel.high => Icons.warning_amber_rounded,
        RiskLevel.critical => Icons.report_rounded,
        RiskLevel.insufficient => Icons.help_outline
      };
}

extension AssessmentText on Assessment {
  String get label => [
        level.label,
        if (score != null) tr.gisScore(decimal(score!))
      ].join(' · ');
  String get reason => mainFactor == null
      ? tr.gisUnknown
      : tr.gisDriver(factorName(mainFactor!));
}

class RiskLegend extends StatelessWidget {
  const RiskLegend({super.key});
  @override
  Widget build(BuildContext context) {
    final ranges = ['0 – <25', '25 – <50', '50 – <75', '75 – 100', ''];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr.gisScale),
      for (final level in RiskLevel.values)
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(level.icon, color: level.color),
            title: Text(level.label),
            subtitle: level == RiskLevel.insufficient
                ? null
                : Text(ranges[level.index].replaceAllMapped(
                    RegExp(r'[0-9]+'), (m) => num0(int.parse(m[0]!))))),
      Text(tr.gisShapes),
      const SizedBox(height: Space.md),
      Text(tr.gisEligibility),
      const SizedBox(height: Space.md),
      Text(tr.gisTiles),
      const SizedBox(height: Space.md),
      Text(tr.creditMapText, style: TextStyle(color: pal.textMuted)),
    ]);
  }
}

class AnalysisSummary extends StatelessWidget {
  final AnalysisResult result;
  const AnalysisSummary(this.result, {super.key});
  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: Space.md, runSpacing: Space.xs, children: [
        Text(tr.gisCount(num0(result.visible.length))),
        Text(tr.gisZoneCount(num0(result.zones.length))),
        Text(tr.gisSingleCount(num0(result.singles.length))),
        Text(tr.gisHighCount(num0(result.ranked.length)),
            style: TextStyle(
                color: result.ranked.isEmpty ? pal.textMuted : pal.danger)),
        if (result.rejected > 0)
          Text(tr.gisExcluded(num0(result.rejected)),
              style: TextStyle(color: pal.warning)),
      ]);
}
