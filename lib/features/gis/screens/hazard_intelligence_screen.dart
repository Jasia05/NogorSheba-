import 'dart:math' as math;

import '../../offline/widgets/freshness.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../config/network_config.dart';
import '../../../l10n/l10n.dart';
import '../../../models/hazard_model.dart';
import '../../../models/user_role.dart';
import '../../../screens/report_details_screen.dart';
import '../../../services/sync_service.dart';
import '../../../state/auth_controller.dart';
import '../../../state/hazard_store.dart';
import '../controllers/gis_controller.dart';
import '../models/gis_analysis.dart';
import '../widgets/gis_details.dart';
import '../widgets/hazard_filter_sheet.dart';
import '../widgets/hazard_heatmap_layer.dart';
import '../widgets/hazard_layers.dart';
import '../widgets/risk_legend.dart';

enum GisMode { zones, heat, points }

class HazardIntelligenceScreen extends StatefulWidget {
  final AppUser? session;
  final MunicipalityAuthority? authority;
  final HazardStore store;
  final AuthController auth;

  const HazardIntelligenceScreen(
      {super.key,
      required this.session,
      required this.auth,
      required this.store,
      this.authority});

  static Future<void> open(BuildContext context,
      {MunicipalityAuthority? authority}) {
    final session = authController.currentUser;
    return Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => HazardIntelligenceScreen(
            session: session,
            auth: authController,
            store: hazardStore,
            authority: authority)));
  }

  @override
  State<HazardIntelligenceScreen> createState() => _IntelligenceState();
}

class _IntelligenceState extends State<HazardIntelligenceScreen> {
  final map = MapController();
  late final GisController model;
  final sync = syncService;
  double opacity = 0.7;
  GisMode mode = GisMode.zones;
  Zone? selected;
  bool ready = false, framed = false;
  LatLng get origin =>
      widget.authority?.center ?? const LatLng(23.8103, 90.4125);
  double get initialZoom => widget.authority?.defaultZoom ?? 7.5;

  @override
  void initState() {
    super.initState();
    model = GisController(
        store: widget.store,
        auth: widget.auth,
        session: widget.session,
        authority: widget.authority);
    model.addListener(_update);
    sync?.addListener(_connectivity);
  }

  void _connectivity() => setState(() {});
  void _update() {
    setState(() {
      selected = null;
    });
    if (!model.authorized) {
      final route = ModalRoute.of(context);
      if (route != null && route.isActive && !route.isCurrent) {
        Navigator.of(context).popUntil((r) => r == route || r.isFirst);
      }
      return;
    }
    _initialFrame();
  }

  void _initialFrame() {
    if (!framed && ready && model.result?.visible.isNotEmpty == true) {
      framed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && model.authorized) _fit(model.result?.visible ?? []);
      });
    }
  }

  @override
  void dispose() {
    sync?.removeListener(_connectivity);
    model.removeListener(_update);
    model.dispose();
    map.dispose();
    super.dispose();
  }

  void _fit(List<RatedSite> points) {
    if (!ready || points.isEmpty) return;
    final locations = points.map(pointLocation).toSet().toList();
    if (locations.length == 1) {
      map.move(locations.single, 17);
    } else {
      final size = map.camera.nonRotatedSize;
      final padding = math.min(48.0, math.min(size.x, size.y) / 5);
      map.fitCamera(CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(locations),
          padding: EdgeInsets.all(padding),
          maxZoom: 17));
    }
  }

  void _zoom(double amount) {
    if (ready) map.move(map.camera.center, map.camera.zoom + amount);
  }

  void _sheet(String title, Widget content, {AnalysisResult? snapshot}) {
    if (!model.authorized) return;
    showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: pal.surface,
        showDragHandle: true,
        builder: (_) => ListenableBuilder(
            listenable: model,
            builder: (context, _) {
              if (!model.authorized) return const SizedBox.shrink();
              if (snapshot != null && snapshot != model.result) {
                return GisSheet(
                    tr.gisTitle,
                    Center(
                        child: Padding(
                            padding: Space.page, child: Text(tr.gisStale))));
              }
              return GisSheet(title, content);
            }));
  }

  void _focus(Zone z) {
    Navigator.pop(context);
    setState(() {
      selected = z;
      mode = GisMode.zones;
    });
    _fit(z.members);
  }

  void _member(RatedSite p) {
    Navigator.pop(context);
    _open(point: p);
  }

  void _directory(AnalysisResult data, bool ranked) {
    _sheet(
        ranked ? tr.gisTop : tr.gisList,
        HazardDirectory(data, ranked: ranked, focus: _focus, onZone: (z) {
          Navigator.pop(context);
          _open(zone: z);
        }, onPoint: _member),
        snapshot: data);
  }

  void _report(String id) {
    if (!model.canOpen(id)) return;
    Navigator.pop(context);
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => ListenableBuilder(
                listenable: Listenable.merge([widget.auth, widget.store]),
                builder: (context, _) => model.canOpen(id)
                    ? ReportDetailsScreen(reportId: id)
                    : Scaffold(
                        appBar: AppBar(),
                        body: Center(child: Text(tr.gisStale))))));
  }

  void _open({Zone? zone, RatedSite? point}) {
    final result = model.result;
    if (result == null) return;
    setState(() {
      selected = zone;
    });
    final id = point?.item.site.id;
    _sheet(
        zone != null ? zoneName(zone) : point!.item.type.label,
        GisDetails(
          zone: zone,
          point: point,
          select: _member,
          report: id != null &&
                  model.canOpen(id) &&
                  identical(widget.store, hazardStore)
              ? () => _report(id)
              : null,
          focus: () {
            if (zone != null) {
              _focus(zone);
              return;
            }
            Navigator.pop(context);
            setState(() {
              mode = GisMode.points;
            });
            _fit([point!]);
          },
        ),
        snapshot: result);
  }

  void _guide() => _sheet(
      tr.gisLegend,
      const SingleChildScrollView(
          padding: EdgeInsets.all(Space.lg), child: RiskLegend()));

  Widget _modeRow() => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: Space.page,
      child: Row(children: [
        for (final item in GisMode.values)
          Padding(
              padding: const EdgeInsets.only(right: Space.sm),
              child: ChoiceChip(
                  label: Text(switch (item) {
                    GisMode.zones => tr.gisZones,
                    GisMode.heat => tr.gisHeat,
                    GisMode.points => tr.gisPoints
                  }),
                  selected: mode == item,
                  onSelected: (_) => setState(() {
                        mode = item;
                      }))),
      ]));
  Widget _status(AnalysisResult? data) {
    if (model.failed) {
      return Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(tr.gisFailure),
        TextButton(onPressed: model.retry, child: Text(tr.gisRetry))
      ]);
    }
    if (data == null) {
      return LinearProgressIndicator(semanticsLabel: tr.gisLoading);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AnalysisSummary(data),
      if (data.visible.isEmpty)
        Text(model.filter.active ? tr.gisFiltered : tr.gisEmpty,
            style: TextStyle(color: pal.text, fontWeight: FontWeight.bold)),
    ]);
  }

  Widget _controls(AnalysisResult? data) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        IconButton(
            tooltip: tr.gisPlus,
            onPressed: () => _zoom(1),
            icon: const Icon(Icons.add)),
        IconButton(
            tooltip: tr.gisMinus,
            onPressed: () => _zoom(-1),
            icon: const Icon(Icons.remove)),
        IconButton(
            tooltip: tr.gisFit,
            onPressed: data == null || data.visible.isEmpty
                ? null
                : () => _fit(data.visible),
            icon: const Icon(Icons.fit_screen_outlined)),
        IconButton(
            tooltip: tr.gisCenter,
            onPressed: () {
              if (ready) map.move(origin, initialZoom);
            },
            icon: const Icon(Icons.my_location)),
        IconButton(
            tooltip: tr.gisList,
            onPressed: data == null ? null : () => _directory(data, false),
            icon: const Icon(Icons.list_alt_rounded)),
        IconButton(
            tooltip: tr.gisTop,
            onPressed: data == null ? null : () => _directory(data, true),
            icon: Icon(Icons.local_fire_department_outlined,
                color: data?.ranked.isNotEmpty == true ? pal.danger : null)),
      ]));

  @override
  Widget build(BuildContext context) {
    final data = model.result;
    final online = AppNetwork.enabled && (sync?.isOnline ?? true);
    return Scaffold(
      appBar: AppBar(
          title:
              Text(tr.gisTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (model.authorized)
              IconButton(
                  tooltip: tr.gisFilters,
                  icon: Badge(
                      isLabelVisible: model.filter.active,
                      child: const Icon(Icons.tune)),
                  onPressed: () => _sheet(
                      tr.gisFilters,
                      HazardFilterSheet(
                          model,
                          opacity,
                          (v) => setState(() {
                                opacity = v;
                              })))),
            if (model.authorized)
              IconButton(
                  tooltip: tr.gisLegend,
                  onPressed: _guide,
                  icon: const Icon(Icons.info_outline)),
          ]),
      body: !model.authorized
          ? Center(
              child: Padding(padding: Space.page, child: Text(tr.gisAccess)))
          : SafeArea(
              child: LayoutBuilder(
                  builder: (context, bounds) => Column(children: [
                        ConstrainedBox(
                            constraints: BoxConstraints(
                                maxHeight: bounds.maxHeight * 0.42),
                            child: SingleChildScrollView(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  _modeRow(),
                                  Padding(
                                      padding: Space.page,
                                      child: Text(filterSummary(model),
                                          style:
                                              TextStyle(color: pal.textMuted))),
                                  if (mode == GisMode.heat)
                                    const Padding(
                                        padding: Space.page,
                                        child: DensityLegend()),
                                  Padding(
                                      padding: Space.page,
                                      child: _status(data)),
                                  Padding(padding: Space.page, child: Text(tr.offGIS)),
                                  Padding(padding: Space.page, child: Freshness(sync)),
                                  if (!online)
                                    Padding(
                                        padding: Space.page,
                                        child: Text(tr.gisOffline,
                                            style: TextStyle(
                                                color: pal.textMuted))),
                                  const SizedBox(height: Space.sm),
                                ]))),
                        Expanded(
                            child: Stack(fit: StackFit.expand, children: [
                          FlutterMap(
                              mapController: map,
                              options: MapOptions(
                                  initialCenter: origin,
                                  initialZoom: initialZoom,
                                  minZoom: 2,
                                  maxZoom: 19,
                                  backgroundColor: pal.surfaceAlt,
                                  onMapReady: () {
                                    ready = true;
                                    _initialFrame();
                                  }),
                              children: [
                                if (online) osmTileLayer(),
                                if (data != null && mode == GisMode.heat)
                                  HazardHeatmapLayer(data.visible, opacity)
                                else if (data != null)
                                  HazardLayers(
                                      data: data,
                                      individual: mode == GisMode.points,
                                      selected: selected,
                                      openZone: (z) => _open(zone: z),
                                      openSite: (p) => _open(point: p)),
                              ]),
                          if (online)
                            Align(
                                alignment: Alignment.bottomRight,
                                child: IgnorePointer(
                                    child: ColoredBox(
                                        color: pal.surface,
                                        child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: Space.xs),
                                            child: Text(tr.gisAttribution,
                                                style: TextStyle(
                                                    color: pal.text,
                                                    fontSize:
                                                        TypeScale.caption)))))),
                        ])),
                        _controls(data),
                      ]))),
    );
  }
}
