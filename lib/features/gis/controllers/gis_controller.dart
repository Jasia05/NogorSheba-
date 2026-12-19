import 'dart:async';
import 'package:flutter/foundation.dart';

import '../../../models/hazard_model.dart';
import '../../../models/user_role.dart';
import '../../../state/auth_controller.dart';
import '../../../state/demo_data.dart';
import '../../../state/hazard_store.dart';
import '../models/gis_analysis.dart';
import '../services/dbscan_service.dart';
import '../services/risk_scoring_service.dart';

Future<AnalysisResult> _execute(AnalysisInput request) =>
    request.items.length >= 100
        ? compute(analyzeHazards, request)
        : Future.sync(() => analyzeHazards(request));

class GisController extends ChangeNotifier {
  final HazardStore store;
  final AuthController auth;
  final MunicipalityAuthority? authority;
  final Future<AnalysisResult> Function(AnalysisInput) execute;
  String? _owner;
  bool _closed = false;
  int _revision = 0;
  Timer? _timer;
  List<Observation>? _items;
  AnalysisResult? result;
  bool failed = false;
  GisSettings settings = const GisSettings();
  GisFilter filter = const GisFilter();

  GisController(
      {required this.store,
      required this.auth,
      required AppUser? session,
      this.authority,
      this.execute = _execute}) {
    if (_matches(session)) _owner = session!.id;
    auth.addListener(_refresh);
    store.addListener(_refresh);
    _refresh();
  }
  bool _matches(AppUser? user) =>
      user != null &&
      user.id.trim().isNotEmpty &&
      (authority == null
          ? user.role == UserRole.citizen && user.authority == null
          : user.isOfficer && user.authority == authority);
  bool get authorized =>
      !_closed &&
      _owner != null &&
      _matches(auth.currentUser) &&
      auth.currentUser?.id == _owner;
  bool get loading => authorized && result == null && !failed;
  bool _eligible(HazardReport r) =>
      r.isOnMap &&
      r.uploaded &&
      r.isSynced &&
      !r.hasPendingChanges &&
      !isDemoReport(r) &&
      (authority == null || r.authority == authority);

  // Existing details screen resolves the first matching ID from the whole store.
  // Decline navigation on an ambiguous ID even if one copy is map-eligible.
  bool canOpen(String id) {
    if (!authorized) return false;
    final matches = store.all.where((r) => r.id == id).take(2).toList();
    return id.trim().isNotEmpty &&
        matches.length == 1 &&
        _eligible(matches.single) &&
        matches.single.latitude.abs() <= 90 &&
        matches.single.longitude.abs() <= 180;
  }

  void _refresh() {
    if (!authorized) {
      _owner = null;
      _items = null;
      _timer?.cancel();
      _revision++;
      result = null;
      filter = const GisFilter();
      settings = const GisSettings();
      notifyListeners();
      return;
    }
    final source = authority == null
        ? store.activeHazards
        : store.forAuthority(authority!);
    final snapshot = <Observation>[
      for (final r in source.where(_eligible))
        (
          site: (id: r.id, lat: r.latitude, lng: r.longitude),
          type: r.type,
          severity: r.severity,
          confirmations: r.confirmationCount,
          witnesses: r.witnessCount,
          seen: r.lastSeen
        )
    ];
    if (listEquals(snapshot, _items)) return;
    _items = List.unmodifiable(snapshot);
    _schedule();
  }

  void configure(GisSettings value) {
    value.validate();
    if (!authorized ||
        (value.meters == settings.meters && value.points == settings.points)) {
      return;
    }
    settings = value;
    _schedule(debounce: true);
  }

  void apply(GisFilter value) {
    if (!authorized) return;
    if (setEquals(filter.types, value.types) &&
        setEquals(filter.ratings, value.ratings) &&
        setEquals(filter.levels, value.levels) &&
        filter.showSingles == value.showSingles) {
      return;
    }
    filter = GisFilter(
        types: Set.unmodifiable(value.types),
        ratings: Set.unmodifiable(value.ratings),
        levels: Set.unmodifiable(value.levels),
        showSingles: value.showSingles);
    _schedule();
  }

  void retry() => _schedule();

  void _schedule({bool debounce = false}) {
    if (!authorized) return;
    final version = ++_revision;
    _timer?.cancel();
    failed = false;
    result = null;
    notifyListeners();
    if (debounce) {
      _timer = Timer(const Duration(milliseconds: 240), () => _run(version));
    } else {
      _run(version);
    }
  }

  Future<void> _run(int version) async {
    try {
      final next = await execute((
        items: _items!,
        filter: filter,
        settings: settings,
        now: DateTime.now()
      ));
      if (!authorized || version != _revision) return;
      result = next;
    } catch (_) {
      if (!authorized || version != _revision) return;
      failed = true;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _revision++;
    _timer?.cancel();
    auth.removeListener(_refresh);
    store.removeListener(_refresh);
    _owner = null;
    _items = null;
    result = null;
    super.dispose();
  }
}
