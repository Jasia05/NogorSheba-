import 'dart:math' as math;
import '../models/route_data.dart';

enum Band { insufficient, lower, moderate, higher }

typedef Match = ({RoadHazard hazard, double distance});

class Exposure {
  final Candidate route;
  final List<Match> hits;
  final double? score;
  final bool incomplete;
  Exposure._(this.route, this.hits, this.score, this.incomplete);
  late final severe = hits.where((m) => m.hazard.severity >= 4).toList();
  late final warnings = hits
      .where((m) =>
          m.hazard.severity >= 4 || m.hazard.type == HazardType.openManhole)
      .toList();
  double? get nearest => hits.firstOrNull?.distance;
  Band get level => score == null
      ? Band.insufficient
      : score! >= 50 || severe.isNotEmpty
          ? Band.higher
          : score! >= 25
              ? Band.moderate
              : Band.lower;
  Map<T, int> counts<T>(T Function(RoadHazard) key) {
    final map = <T, int>{};
    for (final m in hits) {
      map.update(key(m.hazard), (n) => n + 1, ifAbsent: () => 1);
    }
    return map;
  }
}

/// No decay, route length discount or cluster multiplication.
class RouteScorer {
  final double corridor;
  RouteScorer({this.corridor = 40}) {
    if (!corridor.isFinite || corridor <= 0) {
      throw ArgumentError.value(corridor);
    }
  }
  Exposure evaluate(Candidate route, List<RoadHazard> hazards) {
    final hits = <Match>[];
    final seen = <String>{};
    double burden = 0;
    bool unknown = false;
    for (final h in hazards) {
      if (!seen.add(h.id)) continue;
      final d = route.index.distance(h.point, within: corridor);
      if (d == null) continue;
      hits.add((hazard: h, distance: d));
      if (h.severity < 1 || h.severity > 5) {
        unknown = true;
        continue;
      }
      final weight = const [0, 1, 2, 4, 8, 12][h.severity];
      burden += weight *
          (1 - .5 * (d / corridor).clamp(0, 1)) *
          (1 + .02 * h.evidence.clamp(0, 10));
    }
    hits.sort((a, b) {
      final c = a.distance.compareTo(b.distance);
      return c == 0 ? a.hazard.id.compareTo(b.hazard.id) : c;
    });
    final missing = hazards.isEmpty || unknown;
    return Exposure._(route, List.unmodifiable(hits),
        missing ? null : 100 * burden / (8 + burden), missing);
  }
}

class Comparison {
  final List<Exposure> routes;
  Comparison(List<Exposure> results) : routes = List.unmodifiable(results) {
    if (routes.isEmpty) throw ArgumentError('Missing candidates');
  }
  int _travel(Exposure a, Exposure b) {
    final time = a.route.seconds.compareTo(b.route.seconds);
    if (time != 0) return time;
    final length = a.route.meters.compareTo(b.route.meters);
    return length == 0
        ? a.route.signature.compareTo(b.route.signature)
        : length;
  }

  Exposure _best(Iterable<Exposure> choices, double Function(Exposure) cost) =>
      choices.reduce((a, b) {
        final cmp = cost(a).compareTo(cost(b));
        return cmp < 0 || cmp == 0 && _travel(a, b) <= 0 ? a : b;
      });
  late final fastest = _best(routes, (e) => e.route.seconds);
  late final shortest = _best(routes, (e) => e.route.meters);
  double extraSeconds(Exposure e) =>
      math.max(0, e.route.seconds - fastest.route.seconds);
  double extraMeters(Exposure e) =>
      math.max(0, e.route.meters - shortest.route.meters);
  double timeRatio(Exposure e) => extraSeconds(e) / fastest.route.seconds;
  double lengthRatio(Exposure e) => extraMeters(e) / shortest.route.meters;
  late final bool comparable =
      routes.length > 1 && routes.every((e) => !e.incomplete);
  late final Exposure? lowest =
      comparable ? _best(routes, (e) => e.score!) : null;
  bool detour(Exposure e) => timeRatio(e) > .5 || lengthRatio(e) > .5;
  double _cost(Exposure e) =>
      .60 * e.score! / 100 + .25 * timeRatio(e) + .15 * lengthRatio(e);
  late final Exposure? balanced = _recommend();
  Exposure? _recommend() {
    if (!comparable) return null;
    final options = routes.where((e) => !detour(e)).toList();
    if (options.isEmpty) return null;
    final quick = _best(options, (e) => e.route.seconds);
    // Avoid a detour for a negligible change in a heuristic score.
    return _best(
        options.where((e) => e == quick || quick.score! - e.score! >= 3),
        _cost);
  }

  bool get meaningful =>
      comparable && routes.any((r) => r.score! - lowest!.score! >= 3);
  Exposure get initial => balanced ?? fastest;
}
