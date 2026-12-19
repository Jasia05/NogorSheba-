import 'package:latlong2/latlong.dart' show LatLng;
import '../../../models/hazard_model.dart';
import '../../../models/user_role.dart';
import '../../../state/demo_data.dart';
import '../services/arc_index.dart';

export 'package:latlong2/latlong.dart' show LatLng;
export '../../../models/hazard_model.dart' show HazardType, HazardTypeInfo;

typedef Place = ({String name, LatLng point});

enum Stop { start, destination }

enum Problem {
  offline,
  timeout,
  throttled,
  provider,
  invalid,
  noRoute,
  unsupported,
  analysis,
  privateQuery,
  disabled,
  samePoint
}

class Candidate {
  final List<LatLng> path;
  final double meters, seconds;
  final ArcIndex index;
  final String signature;
  Candidate._(this.path, this.meters, this.seconds, this.signature)
      : index = ArcIndex(path);
  factory Candidate(List<LatLng> shape, double meters, double seconds) {
    if (!meters.isFinite || meters <= 0 || !seconds.isFinite || seconds <= 0) {
      throw const FormatException('Invalid cost');
    }
    final points = <LatLng>[];
    final key = StringBuffer();
    String? previous;
    for (final point in shape) {
      if (!validPoint(point)) throw const FormatException('Invalid coordinate');
      if (points.isEmpty || points.last != point) points.add(point);
      final cell =
          '${(point.latitude * 1e5).round()},${(point.longitude * 1e5).round()}';
      if (cell != previous) key.write('$cell;');
      previous = cell;
    }
    if (points.length < 2) throw const FormatException('Missing geometry');
    return Candidate._(
        List.unmodifiable(points), meters, seconds, key.toString());
  }
  double get km => meters / 1000;
  double get minutes => seconds / 60;
}

typedef RoadHazard = ({
  String id,
  LatLng point,
  HazardType type,
  int severity,
  int evidence
});

/// Public map visibility differs from the personal analytics cohort.
/// A report ID with conflicting copies cannot safely open the details screen.
List<RoadHazard> visibleHazards(List<HazardReport> records, AppUser user) {
  final unique = <String, HazardReport?>{};
  for (final r in records) {
    unique[r.id] = unique.containsKey(r.id) ? null : r;
  }
  final out = <RoadHazard>[];
  for (final r in unique.values.whereType<HazardReport>()) {
    if (!r.isOnMap ||
        isDemoReport(r) ||
        r.id.trim().isEmpty ||
        !r.uploaded ||
        !r.isSynced ||
        r.hasPendingChanges ||
        (user.isOfficer && r.authority != user.authority)) {
      continue;
    }
    final point = LatLng(r.latitude, r.longitude);
    if (!validPoint(point)) continue;
    out.add((
      id: r.id,
      point: point,
      type: r.type,
      severity: r.severity >= 1 && r.severity <= 5 ? r.severity : 0,
      evidence:
          ((r.confirmationCount - 1).clamp(0, 10) + r.witnessCount).clamp(0, 10)
    ));
  }
  out.sort((a, b) => a.id.compareTo(b.id));
  return List.unmodifiable(out);
}
