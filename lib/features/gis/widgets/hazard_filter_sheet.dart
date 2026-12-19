import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../models/hazard_model.dart';
import '../controllers/gis_controller.dart';
import '../models/gis_analysis.dart';
import '../services/dbscan_service.dart';
import '../services/risk_scoring_service.dart';
import 'hazard_heatmap_layer.dart';
import 'risk_legend.dart';

class HazardFilterSheet extends StatefulWidget {
  final GisController model;
  final double opacity;
  final ValueChanged<double> changeOpacity;
  const HazardFilterSheet(this.model, this.opacity, this.changeOpacity,
      {super.key});
  @override
  State<HazardFilterSheet> createState() => _FilterState();
}

class _FilterState extends State<HazardFilterSheet> {
  late double opacity = widget.opacity;
  GisController get model => widget.model;
  GisFilter get filter => model.filter;
  GisSettings get settings => model.settings;
  void _apply(
      {Set<HazardType>? types,
      Set<int>? ratings,
      Set<RiskLevel>? levels,
      bool? singles}) {
    model.apply(GisFilter(
        types: types ?? filter.types,
        ratings: ratings ?? filter.ratings,
        levels: levels ?? filter.levels,
        showSingles: singles ?? filter.showSingles));
  }

  Widget _heading(String label) => Padding(
      padding: const EdgeInsets.only(top: Space.md, bottom: Space.xs),
      child: Text(label, style: Theme.of(context).textTheme.titleMedium));
  Widget _choices<T>(String title, List<T> options, Set<T> active,
          String Function(T) label, ValueChanged<Set<T>> update) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _heading(title),
        Wrap(spacing: Space.sm, children: [
          FilterChip(
              label: Text(tr.gisAll),
              selected: active.isEmpty,
              onSelected: (_) => update(<T>{})),
          for (final option in options)
            FilterChip(
                label: Text(label(option)),
                selected: active.contains(option),
                onSelected: (on) {
                  final next = Set<T>.of(active);
                  if (on) {
                    next.add(option);
                  } else {
                    next.remove(option);
                  }
                  update(next.length == options.length ? <T>{} : next);
                }),
        ]),
      ]);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final data = model.result;
        final meters = tr.gisMeters(num0(settings.meters));
        final points = num0(settings.points);
        return SingleChildScrollView(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (data != null) AnalysisSummary(data),
                  if (model.loading)
                    LinearProgressIndicator(semanticsLabel: tr.gisLoading),
                  if (model.failed)
                    TextButton(
                        onPressed: model.retry, child: Text(tr.gisRetry)),
                  if (data != null && data.visible.isEmpty)
                    Text(filter.active ? tr.gisFiltered : tr.gisEmpty),
                  const SizedBox(height: Space.sm),
                  Text(tr.gisFilterHint,
                      style: TextStyle(color: pal.textMuted)),
                  _choices(tr.hazardType, HazardType.values, filter.types,
                      (x) => x.label, (s) => _apply(types: s)),
                  _choices(
                      tr.severityWord,
                      [1, 2, 3, 4, 5, 0],
                      filter.ratings,
                      (x) => x == 0 ? tr.gisUnrated : num0(x),
                      (s) => _apply(ratings: s)),
                  _choices(tr.gisRisk, RiskLevel.values, filter.levels,
                      (x) => x.label, (s) => _apply(levels: s)),
                  SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(tr.gisSingles),
                      value: filter.showSingles,
                      onChanged: (v) => _apply(singles: v)),
                  OutlinedButton(
                      onPressed: () => model.apply(const GisFilter()),
                      child: Text(tr.gisReset)),
                  const Divider(height: Space.xl),
                  _heading([tr.gisEpsilon, meters].join(' · ')),
                  Text(tr.gisDistanceHint),
                  Slider(
                      key: const ValueKey('epsilon'),
                      min: GisSettings.minMeters.toDouble(),
                      max: GisSettings.maxMeters.toDouble(),
                      divisions: GisSettings.maxMeters - GisSettings.minMeters,
                      value: settings.meters,
                      label: meters,
                      semanticFormatterCallback: (v) => tr.gisMeters(num0(v)),
                      onChanged: (v) => model.configure(GisSettings(
                          meters: v.roundToDouble(), points: settings.points))),
                  _heading([tr.gisMinPts, points].join(' · ')),
                  Text(tr.gisPointsHint),
                  Slider(
                      key: const ValueKey('minPts'),
                      min: GisSettings.minPoints.toDouble(),
                      max: GisSettings.maxPoints.toDouble(),
                      divisions: GisSettings.maxPoints - GisSettings.minPoints,
                      value: settings.points.toDouble(),
                      label: points,
                      semanticFormatterCallback: num0,
                      onChanged: (v) => model.configure(GisSettings(
                          meters: settings.meters, points: v.round()))),
                  OutlinedButton(
                      onPressed: () => model.configure(const GisSettings()),
                      child: Text(tr.gisDefaults)),
                  const Divider(height: Space.xl),
                  _heading(
                      [tr.gisOpacity, '${num0(100 * opacity)}%'].join(' · ')),
                  const DensityLegend(),
                  Slider(
                      key: const ValueKey('opacity'),
                      value: opacity,
                      min: 0.2,
                      max: 0.9,
                      divisions: 14,
                      semanticFormatterCallback: (v) => '${num0(100 * v)}%',
                      onChanged: (v) {
                        setState(() {
                          opacity = v;
                        });
                        widget.changeOpacity(v);
                      }),
                  Text(tr.gisHeatHint),
                  const SizedBox(height: Space.md),
                  FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(tr.gisDone)),
                ]));
      });
}

String filterSummary(GisController model) {
  final f = model.filter;
  return [
    if (!f.active) tr.gisAll,
    for (final type in HazardType.values)
      if (f.types.contains(type)) type.label,
    if (f.ratings.isNotEmpty)
      [
        tr.severityWord,
        for (final n in [1, 2, 3, 4, 5, 0])
          if (f.ratings.contains(n)) n == 0 ? tr.gisUnrated : num0(n)
      ].join(' '),
    for (final risk in RiskLevel.values)
      if (f.levels.contains(risk)) risk.label,
    if (!f.showSingles) tr.gisHidden,
    'ε ${tr.gisMeters(num0(model.settings.meters))}',
    '${tr.gisMinPts} ${num0(model.settings.points)}'
  ].join(' · ');
}
