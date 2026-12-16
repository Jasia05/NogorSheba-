import 'dart:math' as math;

/// Only anonymous geometry crosses the spatial algorithm boundary.
typedef Site = ({String id, double lat, double lng});
typedef GeoCenter = ({double lat, double lng});
typedef _Cell = (int, int, int);

class GisSettings {
  static const minMeters = 10, maxMeters = 200, defaultMeters = 50.0;
  static const minPoints = 2, maxPoints = 10, defaultPoints = 3;
  final double meters;
  final int points;
  const GisSettings({this.meters = defaultMeters, this.points = defaultPoints});

  void validate() {
    if (!meters.isFinite || meters < minMeters || meters > maxMeters) {
      throw ArgumentError.value(meters, 'meters');
    }
    RangeError.checkValueInInterval(points, minPoints, maxPoints, 'points');
  }
}

class SpatialCluster {
  final int number;
  final List<Site> members;
  final Set<String> coreIds;
  final GeoCenter center;
  final double radiusMeters;
  int get borderCount => members.length - coreIds.length;

  SpatialCluster._(
      this.number, this.members, this.coreIds, this.center, this.radiusMeters);

  factory SpatialCluster(int number, List<Site> sites, Set<String> cores) {
    double x = 0, y = 0, z = 0;
    for (final p in sites) {
      final lat = p.lat * _rad, lng = p.lng * _rad;
      x += math.cos(lat) * math.cos(lng);
      y += math.cos(lat) * math.sin(lng);
      z += math.sin(lat);
    }
    final c = (
      lat: math.atan2(z, math.sqrt(x * x + y * y)) / _rad,
      lng: math.atan2(y, x) / _rad
    );
    final radius = sites.fold<double>(
        0, (r, p) => math.max(r, distanceMeters(c, (lat: p.lat, lng: p.lng))));
    return SpatialCluster._(
        number, List.unmodifiable(sites), Set.unmodifiable(cores), c, radius);
  }
}

class ClusteringResult {
  final List<SpatialCluster> clusters;
  final List<Site> noise;
  final int rejected;
  ClusteringResult(
      List<SpatialCluster> groups, List<Site> singles, this.rejected)
      : clusters = List.unmodifiable(groups),
        noise = List.unmodifiable(singles);
}

const earthMeters = 6371008.8;
const _rad = math.pi / 180;
double distanceMeters(GeoCenter a, GeoCenter b) {
  final u = math.sin((a.lat - b.lat) * _rad / 2);
  final v = math.sin((a.lng - b.lng) * _rad / 2);
  final h = u * u + math.cos(a.lat * _rad) * math.cos(b.lat * _rad) * v * v;
  return 2 * earthMeters * math.asin(math.sqrt(h.clamp(0, 1)));
}

bool validSite(Site p) =>
    p.id.trim().isNotEmpty && p.lat.abs() <= 90 && p.lng.abs() <= 180;

/// A chord is never longer than its surface arc. Every point within
/// epsilon therefore belongs to the same Cartesian cell or one of 26
/// neighbors, even across the date line and near the poles.
class SpatialIndex {
  final double meters;
  final _bins = <_Cell, List<Site>>{};
  static const _tolerance = 1e-7;

  SpatialIndex(Iterable<Site> sites, this.meters) {
    for (final p in sites) {
      (_bins[_cell(p)] ??= []).add(p);
    }
  }
  _Cell _cell(Site p) {
    final scale = earthMeters / (meters + _tolerance);
    final lat = p.lat * _rad, lng = p.lng * _rad;
    final r = scale * math.cos(lat);
    return (
      (r * math.cos(lng)).floor(),
      (r * math.sin(lng)).floor(),
      (scale * math.sin(lat)).floor()
    );
  }

  Iterable<Site> neighbors(Site p) sync* {
    final (x, y, z) = _cell(p);
    for (var i = x - 1; i <= x + 1; i++) {
      for (var j = y - 1; j <= y + 1; j++) {
        for (var k = z - 1; k <= z + 1; k++) {
          final bin = _bins[(i, j, k)];
          if (bin == null) continue;
          for (final q in bin) {
            if (distanceMeters(
                    (lat: p.lat, lng: p.lng), (lat: q.lat, lng: q.lng)) <=
                meters + _tolerance) {
              yield q;
            }
          }
        }
      }
    }
  }
}

class DbscanService {
  const DbscanService();
  ClusteringResult run(List<Site> input,
      [GisSettings settings = const GisSettings()]) {
    settings.validate();
    final sorted = input.where(validSite).toList()
      ..sort((a, b) {
        final id = a.id.compareTo(b.id);
        if (id != 0) return id;
        final lat = a.lat.compareTo(b.lat);
        return lat != 0 ? lat : a.lng.compareTo(b.lng);
      });
    final unique = <String>{};
    final sites = sorted.where((p) => unique.add(p.id)).toList();
    final index = SpatialIndex(sites, settings.meters);
    final visited = <String>{}, assigned = <String>{};
    final groups = <SpatialCluster>[];
    for (final seed in sites) {
      if (!visited.add(seed.id)) continue;
      final first = index.neighbors(seed).toList();
      if (first.length < settings.points) continue;
      final cores = {seed.id};
      final queue = [seed];
      assigned.add(seed.id);
      void expand(Iterable<Site> near) {
        for (final p in near) {
          if (assigned.add(p.id)) queue.add(p);
        }
      }

      expand(first);
      for (var i = 1; i < queue.length; i++) {
        final p = queue[i];
        // Already visited but not assigned means earlier noise, now border.
        if (!visited.add(p.id)) continue;
        final near = index.neighbors(p).toList();
        if (near.length >= settings.points) {
          cores.add(p.id);
          expand(near);
        }
      }
      queue.sort((a, b) => a.id.compareTo(b.id));
      groups.add(SpatialCluster(groups.length + 1, queue, cores));
    }
    return ClusteringResult(
        groups,
        sites.where((p) => !assigned.contains(p.id)).toList(),
        input.length - sites.length);
  }
}
