import 'dart:math' as math;
import 'package:latlong2/latlong.dart' show LatLng;

bool validPoint(LatLng p) => p.latitude.abs() <= 90 && p.longitude.abs() <= 180;
const earthRadius = 6371008.8;

/// Unit-sphere distances avoid longitude wrapping and polar singularities.
class _Vec {
  final double x, y, z;
  const _Vec(this.x, this.y, this.z);
  factory _Vec.point(LatLng point) {
    if (!validPoint(point)) throw const FormatException('Invalid position');
    final lat = point.latitude * math.pi / 180,
        lon = point.longitude * math.pi / 180;
    return _Vec(math.cos(lat) * math.cos(lon), math.cos(lat) * math.sin(lon),
        math.sin(lat));
  }
  double dot(_Vec v) => x * v.x + y * v.y + z * v.z;
  _Vec cross(_Vec v) =>
      _Vec(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x);
  double get length => math.sqrt(dot(this));
  double angle(_Vec v) => math.atan2(cross(v).length, dot(v));
}

class _Arc {
  final _Vec a, b, n;
  final double norm;
  _Arc(this.a, this.b)
      : n = a.cross(b),
        norm = a.cross(b).length {
    if (a.dot(b) < -0.999999999999) {
      throw const FormatException('Ambiguous arc');
    }
  }
  double distance(_Vec q) {
    if (norm < 1e-14) return a.angle(q);
    // Oriented half spaces bound the minor arc. The projection on the
    // great circle is nearest only when it falls between both endpoints.
    if (n.cross(a).dot(q) >= 0 && b.cross(n).dot(q) >= 0) {
      return math.asin((n.dot(q) / norm).abs().clamp(0.0, 1.0));
    }
    return math.min(a.angle(q), b.angle(q));
  }
}

/// A bounding sphere around the middle vertex with radius bounded by
/// cumulative arc length. Triangle inequality permits conservative pruning.
class _Node {
  final _Vec center;
  final double radius;
  final _Node? left, right;
  final List<_Arc>? leaf;
  _Node._(this.center, this.radius, this.left, this.right, this.leaf);
  factory _Node(List<_Vec> points, List<double> prefix, int i, int j) {
    final mid = (i + j) ~/ 2;
    final r = math.max(prefix[mid] - prefix[i], prefix[j] - prefix[mid]);
    if (j - i <= 8) {
      return _Node._(points[mid], r, null, null,
          [for (int k = i; k < j; k++) _Arc(points[k], points[k + 1])]);
    }
    return _Node._(points[mid], r, _Node(points, prefix, i, mid),
        _Node(points, prefix, mid, j), null);
  }
  double minimum(_Vec q, double best) {
    // Chord <= central angle. Include a rounding margin in the bound.
    final limit = radius + best + 1e-10;
    if (limit < 2 && 2 - 2 * center.dot(q) > limit * limit + 1e-14) return best;
    if (leaf == null) return right!.minimum(q, left!.minimum(q, best));
    for (final edge in leaf!) {
      best = math.min(best, edge.distance(q));
    }
    return best;
  }
}

class ArcIndex {
  final _Node? _tree;
  ArcIndex._(this._tree);
  factory ArcIndex(List<LatLng> path) {
    final points = path.map(_Vec.point).toList();
    if (points.length < 2) return ArcIndex._(null);
    final lengths = [0.0];
    for (int i = 1; i < points.length; i++) {
      lengths.add(lengths.last + points[i - 1].angle(points[i]));
    }
    return ArcIndex._(_Node(points, lengths, 0, points.length - 1));
  }
  double? distance(LatLng point, {double within = double.infinity}) {
    if (_tree == null || !validPoint(point) || within.isNaN || within < 0) {
      return null;
    }
    final max = (within + 1e-6) / earthRadius;
    final rad = _tree!.minimum(_Vec.point(point), max);
    return rad >= max ? null : rad * earthRadius;
  }
}
