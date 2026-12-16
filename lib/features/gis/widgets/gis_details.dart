import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../models/hazard_model.dart';
import '../models/gis_analysis.dart';
import '../services/risk_scoring_service.dart';
import 'risk_legend.dart';

class GisSheet extends StatelessWidget {
  final String title;
  final Widget child;
  const GisSheet(this.title, this.child, {super.key});
  @override
  Widget build(BuildContext context) => SafeArea(
          child: FractionallySizedBox(
        heightFactor: 0.88,
        child: Column(children: [
          Padding(
              padding: Space.page,
              child: Row(children: [
                Expanded(
                    child: Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge)),
                IconButton(
                    tooltip: tr.close,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close)),
              ])),
          const Divider(height: 1),
          Expanded(child: child),
        ]),
      ));
}

class HazardDirectory extends StatelessWidget {
  final AnalysisResult data;
  final bool ranked;
  final ValueChanged<Zone> onZone, focus;
  final ValueChanged<RatedSite> onPoint;
  const HazardDirectory(this.data,
      {super.key,
      required this.ranked,
      required this.onZone,
      required this.onPoint,
      required this.focus});

  @override
  Widget build(BuildContext context) {
    final groups = ranked ? data.ranked : data.zones;
    final count = groups.length + (ranked ? 0 : data.singles.length);
    if (count == 0) {
      return Center(
          child: Padding(
              padding: Space.page,
              child: Text(ranked ? tr.gisNoHigh : tr.gisEmpty)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(Space.md),
      itemCount: count,
      separatorBuilder: (_, i) => const Divider(),
      itemBuilder: (context, i) {
        if (i >= groups.length) {
          final p = data.singles[i - groups.length];
          return _PointTile(p, () => onPoint(p));
        }
        final z = groups[i];
        return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(z.risk.level.icon, color: z.risk.level.color),
            title: Text(
                [zoneName(z), tr.gisCount(num0(z.members.length))].join(' · ')),
            subtitle: Text([
              z.risk.label,
              z.risk.reason,
              if (z.risk.hasCriticalMember) tr.gisPeakAlert
            ].join('\n')),
            trailing: IconButton(
                tooltip: tr.gisFocus,
                onPressed: () => focus(z),
                icon: const Icon(Icons.center_focus_strong)),
            onTap: () => onZone(z));
      },
    );
  }
}

class _PointTile extends StatelessWidget {
  final RatedSite point;
  final VoidCallback open;
  const _PointTile(this.point, this.open);
  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(point.risk.level.icon, color: point.risk.level.color),
        title: Text(point.item.type.label),
        subtitle: Text([
          severity(point.item.severity),
          point.risk.label,
          location(point)
        ].join('\n')),
        onTap: open,
      );
}

String location(RatedSite p) => [
      decimal(p.item.site.lat, '0.00000'),
      decimal(p.item.site.lng, '0.00000')
    ].join(', ');

class GisDetails extends StatelessWidget {
  final Zone? zone;
  final RatedSite? point;
  final VoidCallback focus;
  final ValueChanged<RatedSite> select;
  final VoidCallback? report;
  const GisDetails(
      {super.key,
      this.zone,
      this.point,
      required this.focus,
      required this.select,
      this.report})
      : assert((zone == null) != (point == null));

  @override
  Widget build(BuildContext context) {
    final z = zone, p = point;
    final r = z?.risk ?? p!.risk;
    final level = r.level;
    final stats = <String, String>{
      if (z != null) ...{
        tr.gisCore: num0(z.area.coreIds.length),
        tr.gisBorder: num0(z.area.borderCount),
        tr.gisRadius: tr.gisMeters(decimal(z.area.radiusMeters)),
        tr.gisLocation: [
          decimal(z.area.center.lat, '0.00000'),
          decimal(z.area.center.lng, '0.00000')
        ].join(', '),
        tr.gisAverage: r.score == null ? tr.gisUnrated : decimal(r.average),
        tr.gisMaximum: r.score == null ? tr.gisUnrated : num0(r.maximum),
        tr.gisUnrated: num0(r.unrated),
        for (final entry in r.types.entries) entry.key.label: num0(entry.value),
      },
      if (p != null) ...{
        tr.severityWord: severity(p.item.severity),
        tr.gisLocation: location(p)
      },
      tr.gisLatest: dateFmt('dd MMM yyyy, HH:mm').format(r.latest!.toLocal()),
      tr.gisBase: num0(r.confirmations),
      tr.gisWitness: num0(r.witnesses),
      tr.gisEvidence: num0(r.additional),
    };
    final title = Theme.of(context).textTheme.titleMedium;
    final header = <Widget>[
      Wrap(
          spacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Icon(level.icon, color: level.color),
            Text(r.label,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(color: level.color)),
            if (z != null)
              Text(tr.gisCount(num0(z.members.length)), style: title),
          ]),
      if (r.hasCriticalMember)
        Text(tr.gisPeakAlert,
            style: TextStyle(color: pal.danger, fontWeight: FontWeight.bold)),
      if (r.unrated > 0) Text(tr.gisPartial),
      if (r.clockSkew) Text(tr.gisFuture),
      Wrap(spacing: Space.sm, children: [
        OutlinedButton.icon(
            onPressed: focus,
            icon: const Icon(Icons.center_focus_strong),
            label: Text(tr.gisFocus)),
        if (report != null)
          FilledButton.icon(
              onPressed: report,
              icon: const Icon(Icons.article_outlined),
              label: Text(tr.reportDetailsTitle)),
      ]),
      if (r.score != null) ...[
        Text(tr.gisExplain, style: title),
        Text(r.reason),
        for (final f in Factor.values)
          Text(tr.gisFactor(factorName(f), decimal(100 * r.inputs[f]!),
              decimal(r.contributions[f]!))),
        if (p != null) Text(tr.gisSingleNote),
      ],
      const Divider(),
      for (final stat in stats.entries)
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Space.md,
            children: [
              Text(stat.key, style: TextStyle(color: pal.textMuted)),
              Text(stat.value, style: title)
            ]),
      Text(tr.gisEvidenceNote),
      Text(tr.gisScale),
      if (z != null) Text(tr.gisMembers, style: title),
    ];
    return ListView.builder(
      padding: const EdgeInsets.all(Space.lg),
      itemCount: header.length + (z?.members.length ?? 0),
      itemBuilder: (context, i) {
        if (i < header.length) {
          return Padding(
              padding: const EdgeInsets.only(bottom: Space.md),
              child: header[i]);
        }
        final member = z!.members[i - header.length];
        return _PointTile(member, () => select(member));
      },
    );
  }
}
