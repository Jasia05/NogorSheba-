import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../state/app_settings.dart';
import '../../analytics/models/analytics_data.dart' show severityText, typeText;
import '../controllers/planner.dart';
import '../models/route_data.dart';
import '../services/recommendation.dart';

String issue(AppLocalizations l, Problem p) => switch (p) {
      Problem.offline => l.srOffline,
      Problem.provider => l.srProvider,
      Problem.invalid => l.srInvalid,
      Problem.timeout => l.srTimeout,
      Problem.throttled => l.srBusy,
      Problem.noRoute => l.srNoRoute,
      Problem.unsupported => l.srUnsupported,
      Problem.analysis => l.srAnalysis,
      Problem.samePoint => l.srSame,
      Problem.privateQuery => l.srSearchError,
      Problem.disabled => l.srDisabled
    };

class RouteLabels {
  final AppLocalizations l;
  RouteLabels(this.l);
  late final format = NumberFormat('0.##',
      l.localeName.startsWith('bn') && appSettings.banglaDigits ? 'bn' : 'en');
  String n(num value) => value > 0 && value < .01
      ? '<${format.format(.01)}'
      : format.format(value);
  String title(Comparison c, Exposure e) =>
      '${l.srRoute} ${n(c.routes.indexOf(e) + 1)}';
  String stats(Exposure e) =>
      '${n(e.route.km)} ${l.srKm}  ·  ${n(e.route.minutes)} ${l.srMin}';
  String count(Exposure e) =>
      '${l.srCount} ${n(e.hits.length)}  ·  ${l.srSevere} ${n(e.severe.length)}';
  String risk(Exposure e) => switch (e.level) {
        Band.insufficient => l.srNone,
        Band.lower => l.srLow,
        Band.moderate => l.srMedium,
        Band.higher => l.srHigh
      };
}

class RouteCards extends StatefulWidget {
  final Planner model;
  final ValueChanged<Exposure> choose;
  final ValueChanged<String> open;
  const RouteCards(this.model, this.choose, this.open, {super.key});
  @override
  State<RouteCards> createState() => _CardListState();
}

class _CardListState extends State<RouteCards> {
  int limit = 12;
  String delta(RouteLabels labels, double difference) {
    final sign = difference < 0
        ? '−'
        : difference > 0
            ? '+'
            : '';
    return sign + labels.n(difference.abs());
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;

    final l = context.l10n;
    final c = model.comparison!;
    final labels = RouteLabels(l);
    final n = labels.n;
    final current = model.selected!;
    final single = c.routes.length == 1;
    return SingleChildScrollView(
        padding: Space.page,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.srCoverage),
          if (model.previous || !model.online) Text(l.srOld),
          if (!model.online) Text(l.srOffline),
          if (model.problem != null && model.problem != Problem.offline)
            Text(issue(l, model.problem!)),
          Text(
              single
                  ? l.srOnly
                  : !c.comparable
                      ? l.srUnavailable
                      : !c.meaningful
                          ? l.srSimilar
                          : l.srRoutes,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          for (final e in c.routes)
            Card(
                color: pal.surface,
                margin: const EdgeInsets.symmetric(vertical: Space.sm),
                shape: RoundedRectangleBorder(
                    borderRadius: Radii.lgAll,
                    side: BorderSide(
                        color: e == current ? pal.primary : pal.outline,
                        width: e == current ? 2 : 1)),
                child: Padding(
                    padding: Space.page,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                              header: true,
                              child: Text(
                                  [
                                    labels.title(c, e),
                                    if (e == current) l.srSelected
                                  ].join(' · '),
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: pal.primary,
                                      fontSize: TypeScale.title))),
                          if (!single)
                            Text(
                                [
                                  if (c.fastest == e) l.srFast,
                                  if (c.shortest == e) l.srShort,
                                  if (c.lowest == e && c.meaningful) l.srLeast,
                                  if (c.balanced == e) l.srBalance
                                ].join(' · '),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          Text(labels.stats(e)),
                          Text(labels.count(e)),
                          Text(labels.risk(e),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: e.level == Band.higher
                                      ? pal.danger
                                      : pal.text)),
                          if (e.score != null)
                            Text('${l.srScore} · ${n(e.score!)}/${n(100)}'),
                          if (e.hits.isEmpty) Text(l.srNoHits),
                          if (!single) ...[
                            Text(
                                '${l.srExtraKm} · +${n(c.extraMeters(e) / 1000)} ${l.srKm} (+${n(100 * c.lengthRatio(e))}%)'),
                            Text(
                                '${l.srExtraTime} · +${n(c.extraSeconds(e) / 60)} ${l.srMin} (+${n(100 * c.timeRatio(e))}%)'),
                            if (c.comparable && e != c.fastest)
                              Text(
                                  '${l.srDelta} · ${delta(labels, e.score! - c.fastest.score!)}'),
                            if (c.balanced == e)
                              Text(l.srReason,
                                  style: TextStyle(color: pal.textMuted)),
                            if (c.detour(e))
                              Text(l.srTrade,
                                  style: TextStyle(color: pal.warning)),
                          ],
                          if (e.nearest != null) ...[
                            Text('${l.srNear} · ${l.gisMeters(n(e.nearest!))}'),
                            Text(e
                                .counts((h) => h.type)
                                .entries
                                .map((entry) =>
                                    '${typeText(l, entry.key)} ${n(entry.value)}')
                                .join(' · ')),
                            Text(
                                '${l.severityWord} · ${e.counts((h) => h.severity).entries.map((entry) => '${severityText(l, entry.key)} ${n(entry.value)}').join(' · ')}')
                          ],
                          if (e != current)
                            OutlinedButton.icon(
                                onPressed: () => widget.choose(e),
                                icon: const Icon(Icons.alt_route),
                                label: Text(l.srUse))
                        ]))),
          Text('${l.gisMeters(n(model.scorer.corridor))} · ${l.srCorridor}'),
          if (current.warnings.isNotEmpty) ...[
            const SizedBox(height: Space.lg),
            Text('${labels.title(c, current)} · ${l.srWarnings}',
                style:
                    TextStyle(fontWeight: FontWeight.bold, color: pal.danger)),
            for (final m in current.warnings.take(limit))
              TextButton.icon(
                  onPressed: () => widget.open(m.hazard.id),
                  icon: const Icon(Icons.warning_amber_rounded),
                  label: Text(
                      '${typeText(l, m.hazard.type)} · ${severityText(l, m.hazard.severity)}\n${l.srWithin} · ${l.gisMeters(n(m.distance))} · ${l.reportDetailsTitle}')),
            if (current.warnings.length > limit)
              TextButton(
                  onPressed: () => setState(() => limit += 12),
                  child: Text(l.anMore))
          ],
          Text(l.srDrive),
          const SizedBox(height: Space.lg)
        ]));
  }
}
