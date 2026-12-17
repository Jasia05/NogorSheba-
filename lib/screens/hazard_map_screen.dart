import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../config/app_theme.dart';
import '../config/design_tokens.dart';
import '../config/network_config.dart';
import '../features/gis/screens/hazard_intelligence_screen.dart';
import '../features/profile/services/account_security.dart';
import '../features/routing/controllers/planner.dart';
import '../features/routing/models/route_data.dart';
import '../features/routing/services/recommendation.dart';
import '../features/routing/services/routing_provider.dart';
import '../features/routing/widgets/place_search.dart';
import '../features/routing/widgets/planner_tiles.dart';
import '../features/routing/widgets/route_cards.dart';
import '../l10n/l10n.dart';
import '../services/sync_service.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import 'report_details_screen.dart';

class HazardMapScreen extends StatefulWidget {
  final Planner? planner;
  const HazardMapScreen({super.key, this.planner});
  @override
  State<HazardMapScreen> createState() => _HazardMapScreenState();
}

enum _Page { map, search, compare, credits }

class _HazardMapScreenState extends State<HazardMapScreen> {
  final map = MapController();
  late final Planner model;
  bool alternatives = true, ready = false;
  Candidate? fitted;
  _Page page = _Page.map;

  @override
  void initState() {
    super.initState();
    model = widget.planner ??
        Planner(
            auth: authController,
            identity: accountSecurity?.backend,
            store: hazardStore,
            sync: syncService,
            provider:
                PublicRouting(online: () => syncService?.isOnline ?? true));
    model.addListener(_changed);
  }

  void _changed() {
    if (!mounted) return;
    if (!model.active || page == _Page.compare && model.comparison == null) {
      page = _Page.map;
    }
    if (model.selected?.route != fitted) _scheduleFit();
    setState(() {});
  }

  void _scheduleFit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !ready || !model.active || page != _Page.map) return;
      fitted = model.selected?.route;
      final points = [
        model.start.point,
        model.destination.point,
        for (final e in model.comparison?.routes ?? <Exposure>[])
          if (alternatives || e == model.selected) ...e.route.path
      ];
      final size = map.camera.nonRotatedSize;
      if (size.x <= 0 || size.y <= 0) return;
      final padding = math.min(38.0, math.min(size.x, size.y) / 5);
      map.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(points),
          padding: EdgeInsets.all(padding),
          maxZoom: 17));
    });
  }

  @override
  void dispose() {
    model.removeListener(_changed);
    model.dispose();
    map.dispose();
    super.dispose();
  }

  void back() {
    model.edit();
    setState(() => page = _Page.map);
    _scheduleFit();
  }

  void details(String id) {
    if (model.canOpen(id)) ReportDetailsScreen.open(context, id);
  }

  void credits() => setState(() => page = _Page.credits);
  String location(Place p) {
    final l = context.l10n;
    if (p == Planner.initialStart) return l.mapDefaultStart;
    if (p == Planner.initialDestination) return l.mapDefaultDest;
    return p.name.isEmpty
        ? l.mapGpsPoint(p.point.latitude.toStringAsFixed(4),
            p.point.longitude.toStringAsFixed(4))
        : p.name;
  }

  Widget endpoint(Stop stop) {
    final l = context.l10n;
    final start = stop == Stop.start;
    final title = start ? l.srStart : l.srEnd;
    final place = start ? model.start : model.destination;
    return Expanded(
        child: Semantics(
            selected: model.target == stop,
            child: TextButton(
                style: TextButton.styleFrom(
                    backgroundColor:
                        model.target == stop ? pal.surfaceAlt : pal.surface,
                    minimumSize: const Size(48, 48),
                    shape: const RoundedRectangleBorder(
                        borderRadius: Radii.mdAll)),
                onPressed: () => model.edit(stop),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(location(place),
                      style: TextStyle(
                          color: pal.text, fontSize: TypeScale.caption),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis)
                ]))));
  }

  Widget geography() {
    final l = context.l10n;
    final selected = model.selected;
    final paths = model.comparison?.routes ?? <Exposure>[];
    return FlutterMap(
        mapController: map,
        options: MapOptions(
            initialCenter: model.start.point,
            initialZoom: 11,
            maxZoom: 19,
            onMapReady: () {
              ready = true;
              if (model.selected != null) _scheduleFit();
            },
            onTap: (_, p) {
              if (model.active) model.locate((point: p, name: ''));
            }),
        children: [
          if (AppNetwork.enabled && model.online) const PlannerTiles(),
          if (selected != null)
            PolylineLayer(polylines: [
              if (alternatives)
                for (final e in paths)
                  if (e != selected)
                    Polyline(
                        points: e.route.path,
                        color: pal.warning,
                        strokeWidth: 5,
                        pattern: const StrokePattern.dotted()),
              Polyline(
                  points: selected.route.path,
                  strokeWidth: 7,
                  borderStrokeWidth: 2,
                  borderColor: pal.surface,
                  color: pal.primary)
            ]),
          MarkerLayer(markers: [
            for (final h in model.hazards)
              Marker(
                  point: h.point,
                  width: 48,
                  height: 48,
                  child: IconButton(
                      tooltip: '${h.type.label} · ${l.reportDetailsTitle}',
                      onPressed: () => details(h.id),
                      icon: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                              color: h.severity >= 4
                                  ? AppPalette.strongDanger
                                  : AppPalette.strongWarning,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: pal.onStrong, width: 2)),
                          child: Icon(Icons.warning,
                              color: pal.onStrong, size: 18)))),
            for (final s in Stop.values)
              Marker(
                  point: s == Stop.start
                      ? model.start.point
                      : model.destination.point,
                  width: 48,
                  height: 48,
                  child: IconButton(
                      tooltip: s == Stop.start ? l.srStart : l.srEnd,
                      onPressed: () => model.edit(s),
                      icon: Icon(
                          s == Stop.start
                              ? Icons.trip_origin
                              : Icons.location_on,
                          color: s == Stop.start ? pal.success : pal.danger,
                          size: 33)))
          ])
        ]);
  }

  Widget summary() {
    final l = context.l10n;
    final e = model.selected;
    final labels = RouteLabels(l);
    final multi = (model.comparison?.routes.length ?? 0) > 1;
    return SingleChildScrollView(
        key: ValueKey((e?.route, model.problem)),
        padding: const EdgeInsets.symmetric(
            horizontal: Space.lg, vertical: Space.sm),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!model.active)
            Text(l.srSession)
          else ...[
            if (!model.online) Text(l.srOffline),
            if (model.loading) ...[
              Text(l.srLoading),
              const LinearProgressIndicator()
            ],
            if (model.problem != null && model.problem != Problem.offline)
              Text(issue(l, model.problem!),
                  style: TextStyle(color: pal.danger)),
            if (e != null) ...[
              if (model.previous || !model.online)
                Text(l.srOld, style: TextStyle(color: pal.warning)),
              Row(children: [
                Expanded(
                    child: Text(
                        '${labels.title(model.comparison!, e)} · ${labels.stats(e)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: TypeScale.title))),
                IconButton(
                    onPressed: _scheduleFit,
                    tooltip: l.srFit,
                    icon: const Icon(Icons.center_focus_strong))
              ]),
              Text(labels.count(e)),
              Text(labels.risk(e),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: e.level == Band.higher ? pal.danger : pal.text)),
              if (e.warnings.isNotEmpty)
                Text('⚠ ${l.srWarnings} · ${labels.n(e.warnings.length)}',
                    style: TextStyle(color: pal.danger)),
              FilledButton.icon(
                  onPressed: () => setState(() => page = _Page.compare),
                  icon: const Icon(Icons.alt_route),
                  label: Text(multi ? l.srCompare : l.srDetails)),
              if (!multi) Text(l.srOnly),
              Text(l.srLegend),
              if (multi)
                CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.srOthers),
                    value: alternatives,
                    onChanged: (v) {
                      setState(() => alternatives = v ?? true);
                      _scheduleFit();
                    }),
              Text(l.srCoverage),
            ] else
              Text(l.srPick),
            if (!model.loading)
              OutlinedButton.icon(
                  onPressed: () => model.plan(refresh: true),
                  icon: const Icon(Icons.directions),
                  label: Text(model.problem != null
                      ? l.gisRetry
                      : e == null
                          ? l.srFind
                          : l.srRefresh)),
            Text(l.srPrivate,
                style: TextStyle(
                    color: pal.textMuted, fontSize: TypeScale.caption)),
            Text(l.srDrive,
                style: TextStyle(
                    color: pal.textMuted, fontSize: TypeScale.caption)),
          ]
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final main = page == _Page.map;
    final title = switch (page) {
      _Page.map => l.srTitle,
      _Page.search => l.srSearch,
      _Page.compare =>
        (model.comparison?.routes.length ?? 0) > 1 ? l.srCompare : l.srDetails,
      _Page.credits => l.srCredits
    };
    return PopScope(
        canPop: main,
        onPopInvokedWithResult: (done, _) {
          if (!done && !main) back();
        },
        child: Scaffold(
            appBar: AppBar(
                leading: main
                    ? null
                    : IconButton(
                        tooltip: l.srBack,
                        onPressed: back,
                        icon: const Icon(Icons.arrow_back)),
                title: Text(title,
                    style: const TextStyle(fontSize: TypeScale.title)),
                actions: main
                    ? [
                        IconButton(
                            tooltip: l.srCredits,
                            onPressed: credits,
                            icon: const Icon(Icons.info_outline)),
                        IconButton(
                            tooltip: l.gisTitle,
                            icon: const Icon(Icons.layers_outlined),
                            onPressed: () =>
                                HazardIntelligenceScreen.open(context))
                      ]
                    : null),
            body: SafeArea(
                child: Stack(fit: StackFit.expand, children: [
              Offstage(
                  offstage: !main,
                  child: Column(children: [
                    if (model.active)
                      Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: Space.sm),
                          child: Row(children: [
                            endpoint(Stop.start),
                            const SizedBox(width: Space.xs),
                            endpoint(Stop.destination),
                            IconButton(
                                tooltip: l.srSearch,
                                onPressed: () {
                                  model.edit();
                                  setState(() => page = _Page.search);
                                },
                                icon: const Icon(Icons.search))
                          ])),
                    Expanded(
                        flex: 5,
                        child: model.active
                            ? geography()
                            : const SizedBox.shrink()),
                    Text(l.srAttribution,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: TypeScale.caption, color: pal.text)),
                    Expanded(flex: 4, child: summary())
                  ])),
              if (page == _Page.search)
                PlaceSearch(model, (place) {
                  model.locate(place);
                  back();
                }),
              if (page == _Page.compare)
                RouteCards(model, (e) {
                  model.choose(e);
                  back();
                }, details),
              if (page == _Page.credits)
                ListView(padding: Space.page, children: [
                  Text(l.creditMapText),
                  Text(l.srPrivate),
                  Text(l.srNotice),
                  Text(l.srCoverage),
                  SelectableText(l.srSources)
                ])
            ]))));
  }
}
