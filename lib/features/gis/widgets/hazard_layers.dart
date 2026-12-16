import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../models/hazard_model.dart';
import '../models/gis_analysis.dart';
import '../services/risk_scoring_service.dart';
import 'risk_legend.dart';

LatLng pointLocation(RatedSite p) => LatLng(p.item.site.lat, p.item.site.lng);
LatLng zoneLocation(Zone z) => LatLng(z.area.center.lat, z.area.center.lng);

class HazardLayers extends StatelessWidget {
  final AnalysisResult data;
  final bool individual;
  final Zone? selected;
  final ValueChanged<Zone> openZone;
  final ValueChanged<RatedSite> openSite;
  const HazardLayers(
      {super.key,
      required this.data,
      required this.individual,
      required this.selected,
      required this.openZone,
      required this.openSite});

  @override
  Widget build(BuildContext context) {
    final groups = individual ? const <Zone>[] : data.zones;
    final points = individual ? data.visible : data.singles;
    return Stack(fit: StackFit.expand, children: [
      if (groups.isNotEmpty)
        IgnorePointer(
            child: CircleLayer(circles: [
          for (final z in groups)
            if (z.area.radiusMeters > 0.01)
              CircleMarker(
                  point: zoneLocation(z),
                  radius: z.area.radiusMeters,
                  useRadiusInMeter: true,
                  color: z.risk.level.color
                      .withValues(alpha: z.risk.elevated ? 0.32 : 0.17),
                  borderStrokeWidth: selected == z
                      ? 5
                      : z.risk.elevated
                          ? 3
                          : 2,
                  borderColor: selected == z ? pal.primary : z.risk.level.color)
        ])),
      MarkerLayer(rotate: true, markers: [
        for (final z in groups.reversed)
          Marker(
              point: zoneLocation(z),
              width: 68,
              height: 56,
              child: _Badge(
                  z.risk,
                  [zoneName(z), tr.gisCount(num0(z.members.length))]
                      .join(' · '),
                  count: z.members.length,
                  selected: z == selected,
                  open: () => openZone(z))),
        // Critical points paint last so a coincident low-risk pin cannot hide them.
        for (final critical in [false, true])
          for (final p in points)
            if (p.risk.hasCriticalMember == critical)
              Marker(
                  point: pointLocation(p),
                  width: Sizes.minTap,
                  height: Sizes.minTap,
                  child: _Badge(p.risk, p.item.type.label,
                      open: () => openSite(p))),
      ])
    ]);
  }
}

class _Badge extends StatelessWidget {
  final Assessment risk;
  final String title;
  final bool selected;
  final int? count;
  final VoidCallback open;
  const _Badge(this.risk, this.title,
      {required this.open, this.selected = false, this.count});
  @override
  Widget build(BuildContext context) {
    final color = risk.level.color;
    final label = [
      title,
      risk.label,
      if (risk.hasCriticalMember) tr.gisPeakAlert
    ].join(' · ');
    return Semantics(
        label: label,
        button: true,
        selected: selected,
        excludeSemantics: true,
        onTap: open,
        child: Tooltip(
            message: label,
            excludeFromSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: open,
              child: Stack(alignment: Alignment.center, children: [
                DecoratedBox(
                    decoration: BoxDecoration(
                        color: pal.surface,
                        borderRadius:
                            count != null ? Radii.lgAll : Radii.pillAll,
                        border: Border.all(
                            color: selected ? pal.primary : color,
                            width: selected
                                ? 4
                                : risk.elevated
                                    ? 3
                                    : 2),
                        boxShadow: kElevationToShadow[3]),
                    child: Padding(
                        padding: const EdgeInsets.all(Space.xs),
                        child: count == null
                            ? Icon(Icons.location_on_rounded,
                                color: color, size: Sizes.iconLg)
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(risk.level.icon,
                                          color: color, size: Sizes.iconSm),
                                      Text(num0(count!),
                                          style: TextStyle(
                                              color: pal.text,
                                              fontWeight: FontWeight.bold,
                                              fontSize: TypeScale.title))
                                    ])))),
                if (risk.hasCriticalMember)
                  Positioned(
                      top: 0,
                      right: 0,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                              shape: BoxShape.circle, color: pal.surface),
                          child: Icon(Icons.report,
                              color: pal.danger, size: Sizes.icon))),
              ]),
            )));
  }
}
