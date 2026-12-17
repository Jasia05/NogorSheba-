import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../state/auth_controller.dart';
import '../../../state/hazard_store.dart';
import '../../../services/sync_service.dart';
import '../../profile/services/account_security.dart';
import '../../../models/user_role.dart';
import '../models/route_data.dart';
import '../services/arc_index.dart';
import '../services/routing_provider.dart';
import '../services/recommendation.dart';

class Planner extends ChangeNotifier {
  final AuthController auth;
  final AccountSecurityBackend? identity;
  final HazardStore store;
  final SyncService? sync;
  final RoutingProvider provider;
  final RouteScorer scorer;
  final DateTime Function() clock;
  AppUser? _owner;
  StreamSubscription<String?>? _session;
  bool _closed = false;
  int _request = 0, _search = 0;
  static const initialStart = (point: LatLng(23.8103, 90.4125), name: '');
  static const initialDestination = (point: LatLng(22.3569, 91.7832), name: '');
  Place start = initialStart, destination = initialDestination;
  Stop target = Stop.destination;
  bool loading = false, searching = false, submitted = false, previous = false;
  Problem? problem, searchProblem;
  DateTime? retrieved;
  List<Place> results = const [];
  final _cache = <String, List<Place>>{};
  List<RoadHazard> hazards = const [];
  List<Candidate> _paths = const [];
  Comparison? comparison;
  Exposure? selected;
  bool get online => provider.enabled;
  bool _mapOnly = false;
  bool get searchAvailable => provider.searchAvailable && !_mapOnly;
  void stopSearch() {
    _mapOnly = true;
    _cache.clear();
    edit();
  }

  bool get active =>
      !_closed &&
      _owner != null &&
      identical(auth.currentUser, _owner) &&
      _owner!.id.trim().isNotEmpty &&
      _owner!.id == identity?.current?.uid &&
      _owner!.isOfficer == (_owner!.authority != null);
  Planner(
      {required this.auth,
      required this.identity,
      required this.store,
      required this.provider,
      this.sync,
      RouteScorer? scorer,
      this.clock = DateTime.now})
      : scorer = scorer ?? RouteScorer(),
        _owner = auth.currentUser {
    if (!active) {
      _owner = null;
      return;
    }
    auth.addListener(_check);
    store.addListener(_update);
    sync?.addListener(_connection);
    hazards = visibleHazards(store.all, _owner!);
    _session = identity!.sessions.listen((id) {
      if (id != _owner?.id) {
        _expire();
      } else {
        _check();
      }
    }, onDone: _expire, onError: (Object _) => _expire());
  }
  void _check() {
    if (!active) _expire();
  }

  void _connection() {
    if (!active) {
      _expire();
      return;
    }
    if (!online) {
      _request++;
      _search++;
      previous = selected != null;
      if (loading) problem = Problem.offline;
      if (searching) searchProblem = Problem.offline;
      loading = false;
      searching = false;
    }
    notifyListeners();
  }

  void _invalidate() {
    _request++;
    _paths = const [];
    comparison = null;
    selected = null;
    retrieved = null;
    previous = false;
    problem = null;
    loading = false;
  }

  void _expire() {
    if (_closed || _owner == null) return;
    _detach();
    notifyListeners();
  }

  bool _released = false;
  void _closeProvider() {
    if (!_released) {
      provider.close();
      _released = true;
    }
  }

  void _detach() {
    _owner = null;
    _session?.cancel();
    _session = null;
    store.removeListener(_update);
    auth.removeListener(_check);
    sync?.removeListener(_connection);
    _invalidate();
    _resetSearch();
    _cache.clear();
    hazards = const [];
    start = initialStart;
    destination = initialDestination;
    _closeProvider();
  }

  void _update() {
    if (!active) {
      _expire();
      return;
    }
    final next = visibleHazards(store.all, _owner!);
    if (listEquals(hazards, next)) return;
    hazards = next;
    if (_paths.isNotEmpty) _analyze();
    notifyListeners();
  }

  void _analyze() {
    final old = selected?.route.signature;
    try {
      final c = Comparison(
          [for (final path in _paths) scorer.evaluate(path, hazards)]);
      comparison = c;
      selected = c.routes.where((e) => e.route.signature == old).firstOrNull ??
          c.initial;
      if (problem == Problem.analysis) problem = null;
    } catch (_) {
      comparison = null;
      selected = null;
      problem = Problem.analysis;
    }
  }

  bool canOpen(String id) =>
      active &&
      store.all.where((r) => r.id == id).take(2).length == 1 &&
      hazards.any((h) => h.id == id);
  void choose(Exposure route) {
    if (!active || comparison?.routes.contains(route) != true) return;
    selected = route;
    notifyListeners();
  }

  void _resetSearch() {
    _search++;
    results = const [];
    submitted = false;
    searching = false;
    searchProblem = null;
  }

  void edit([Stop? stop]) {
    if (!active) return;
    if (stop != null) target = stop;
    _resetSearch();
    notifyListeners();
  }

  void locate(Place place) {
    if (!active || !validPoint(place.point)) return;
    final last = target == Stop.start ? start : destination;
    if (last.point != place.point) _invalidate();
    if (target == Stop.start) {
      start = place;
      target = Stop.destination;
    } else {
      destination = place;
    }
    _resetSearch();
    notifyListeners();
  }

  Future<void> search(String query) async {
    if (!active || searching || !searchAvailable) return;
    _resetSearch();
    final token = _search;
    final key = query.trim().toLowerCase();
    submitted = true;
    if (_cache.containsKey(key)) {
      results = _cache[key]!;
      notifyListeners();
      return;
    }
    if (!online) {
      searchProblem = Problem.offline;
      notifyListeners();
      return;
    }
    searching = true;
    notifyListeners();
    try {
      final found = await provider.places(query);
      if (!active || token != _search) return;
      if (_cache.length >= 32) _cache.remove(_cache.keys.first);
      results = _cache[key] = List.unmodifiable(found);
    } catch (e) {
      if (active && token == _search) {
        searchProblem = e is Problem ? e : Problem.provider;
      }
    } finally {
      if (active && token == _search) {
        searching = false;
        notifyListeners();
      }
    }
  }

  Future<void> plan({bool refresh = false}) async {
    if (!active || loading) return;
    if (problem == Problem.analysis && _paths.isNotEmpty) {
      _analyze();
      notifyListeners();
      return;
    }
    if (!online) {
      problem = Problem.offline;
      previous = selected != null;
      notifyListeners();
      return;
    }
    if (start.point == destination.point) {
      problem = Problem.samePoint;
      notifyListeners();
      return;
    }
    if (!refresh && selected != null && problem == null) return;
    final token = ++_request;
    final alternatives = problem != Problem.unsupported;
    loading = true;
    previous = selected != null;
    problem = null;
    notifyListeners();
    try {
      final found = await provider.routes(start.point, destination.point,
          alternatives: alternatives);
      if (!active || token != _request) return;
      if (found.isEmpty) throw Problem.noRoute;
      _paths = List.unmodifiable(found);
      retrieved = clock();
      previous = false;
      _analyze();
    } catch (e) {
      if (!active || token != _request) return;
      problem = e is Problem ? e : Problem.provider;
      if (problem == Problem.noRoute || problem == Problem.invalid) {
        _paths = const [];
        selected = null;
        comparison = null;
        retrieved = null;
        previous = false;
      }
    } finally {
      if (active && token == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    if (_owner != null) {
      _detach();
    } else if (!_closed) {
      _closeProvider();
    }
    _closed = true;
    super.dispose();
  }
}
