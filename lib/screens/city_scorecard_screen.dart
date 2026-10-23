import 'package:flutter/material.dart';

import '../models/hazard_model.dart';
import '../models/user_role.dart';
import '../services/accountability.dart';
import '../state/hazard_store.dart';
import 'report_details_screen.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// সিটি কর্পোরেশনগুলোর পাবলিক স্কোরকার্ড: কত দ্রুত মেরামত, কতগুলো আবার খোলা,
/// সবচেয়ে পুরোনো খোলা অভিযোগ। ফোনে sync হওয়া রিপোর্ট থেকে হিসাব।
class CityScorecardScreen extends StatelessWidget {
  const CityScorecardScreen({super.key});

  static const cities = [
    MunicipalityAuthority.dncc,
    MunicipalityAuthority.dscc,
    MunicipalityAuthority.ccc,
  ];

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const CityScorecardScreen()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.homeScorecard),
      ),
      body: ListenableBuilder(
        listenable: hazardStore,
        builder: (context, _) {
          final now = DateTime.now();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(tr.scorecardIntro,
                  style: TextStyle(color: pal.textMuted, fontSize: 13)),
              const SizedBox(height: 12),
              for (final c in cities) ...[
                AccountabilityPanel(score: scoreFor(c, hazardStore.all, now)),
                const SizedBox(height: 14),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// একটি কর্তৃপক্ষের হিসাব (পাবলিক স্কোরকার্ড ও officer ড্যাশবোর্ড দুই জায়গাতেই)।
class AccountabilityPanel extends StatelessWidget {
  final AuthorityScore score;
  final bool showTitle;
  const AccountabilityPanel(
      {super.key, required this.score, this.showTitle = true});

  @override
  Widget build(BuildContext context) {
    final s = score;
    final now = DateTime.now();
    String days(double? d) => d == null ? "—" : d.toStringAsFixed(1);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: pal.surface, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (showTitle) ...[
          Text(s.authority.fullName,
              style: TextStyle(
                  color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
        ],
        Wrap(spacing: 10, runSpacing: 10, children: [
          _metric(tr.mAvgDays, days(s.avgDaysToRepair), pal.primary),
          _metric(tr.mReopened, num0(s.reopened),
              s.reopened > 0 ? pal.danger : pal.textMuted),
          _metric(
              tr.mFixesHeld,
              s.fixConfirmedPct == null
                  ? "—"
                  : '${num0(s.fixConfirmedPct!.round())}%',
              pal.success),
          _metric(tr.mOpenRepaired, '${num0(s.open)} / ${num0(s.repaired)}',
              pal.warning),
        ]),
        const SizedBox(height: 12),
        Text(tr.oldestOpen,
            style: TextStyle(color: pal.textMuted, fontSize: 13)),
        const SizedBox(height: 4),
        if (s.oldestOpen.isEmpty)
          Text(tr.noneParty,
              style: TextStyle(color: pal.textMuted, fontSize: 13))
        else
          for (final r in s.oldestOpen)
            InkWell(
              onTap: () => ReportDetailsScreen.open(context, r.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Text(r.type.emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(r.address ?? "${r.type.label} · ${r.id}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: pal.text, fontSize: 13)),
                  ),
                  Text(tr.daysShort(num0(daysOpen(r, now))),
                      style: TextStyle(
                          color:
                              daysOpen(r, now) > 30 ? pal.danger : pal.warning,
                          fontWeight: FontWeight.bold)),
                  if (r.status == ComplaintStatus.pending)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(Icons.hourglass_top_rounded,
                          size: 14, color: pal.textMuted),
                    ),
                ]),
              ),
            ),
      ]),
    );
  }

  Widget _metric(String label, String value, Color color) => Container(
        width: 140,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: pal.surfaceAlt, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: pal.textMuted, fontSize: 12)),
        ]),
      );
}
