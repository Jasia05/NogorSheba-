import 'package:flutter_application_1/features/routing/models/route_data.dart';
import 'package:flutter_application_1/features/routing/services/routing_provider.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';

export 'package:flutter_application_1/features/routing/controllers/planner.dart';
export 'package:flutter_application_1/features/routing/services/arc_index.dart';
export 'package:flutter_application_1/features/routing/models/route_data.dart';
export 'package:flutter_application_1/features/routing/services/routing_provider.dart';
export 'package:flutter_application_1/features/routing/services/recommendation.dart';
export 'package:flutter_application_1/models/hazard_model.dart';
export 'package:flutter_application_1/models/user_role.dart';
export 'package:flutter_application_1/state/hazard_store.dart';
export '../profile/fixtures.dart' show FakeSecurity, Session;

const origin = LatLng(0, 0), end = LatLng(0, .01), mid = LatLng(0, .005);
final now = DateTime.utc(2026, 5);
const citizen = AppUser(id: 'a', displayName: 'A', role: UserRole.citizen);
final direct = Candidate([origin, end], 1112, 100);
final bypass = Candidate([origin, const LatLng(.002, .005), end], 1200, 110);
RoadHazard road(
        {String id = 'one',
        int severity = 4,
        int evidence = 0,
        LatLng point = mid,
        HazardType type = HazardType.roadCrack}) =>
    (id: id, point: point, type: type, severity: severity, evidence: evidence);
HazardReport report(String id,
        {int severity = 4,
        LatLng point = mid,
        bool uploaded = true,
        ReportSource source = ReportSource.citizen,
        ComplaintStatus status = ComplaintStatus.inProgress,
        MunicipalityAuthority area = MunicipalityAuthority.dncc}) =>
    HazardReport(
        id: id,
        severity: severity,
        type: HazardType.roadCrack,
        confidence: .7,
        latitude: point.latitude,
        longitude: point.longitude,
        timestamp: now,
        uploaded: uploaded,
        status: status,
        syncStatus: uploaded ? SyncStatus.synced : SyncStatus.pending,
        source: source,
        reporterId: 'other',
        authority: area);

class FakeProvider implements RoutingProvider {
  @override
  bool enabled = true;
  @override
  bool searchAvailable = true;
  int calls = 0, searches = 0;
  bool closed = false, lastAlternatives = true;
  Future<List<Candidate>> Function() answer = () async => [direct, bypass];
  Future<List<Place>> Function(String) lookup =
      (q) async => [(name: q, point: end)];
  @override
  Future<List<Candidate>> routes(LatLng from, LatLng to,
      {bool alternatives = true}) {
    calls++;
    lastAlternatives = alternatives;
    return answer();
  }

  @override
  Future<List<Place>> places(String query) {
    searches++;
    return lookup(query);
  }

  @override
  void close() {
    closed = true;
  }
}
