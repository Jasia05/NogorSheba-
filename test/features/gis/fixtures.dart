import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/state/auth_controller.dart';

const citizen = AppUser(id: 'c', displayName: 'C', role: UserRole.citizen);
const officer = AppUser(
    id: 'o',
    displayName: 'O',
    role: UserRole.municipality,
    authority: MunicipalityAuthority.dncc);

class TestSession extends AuthController {
  AppUser? value;
  TestSession(this.value);
  @override
  AppUser? get currentUser => value;
  void change(AppUser? user) {
    value = user;
    notifyListeners();
  }
}

HazardReport report(String id,
        {double shift = 0,
        int severity = 5,
        HazardType type = HazardType.openManhole,
        ComplaintStatus status = ComplaintStatus.inProgress,
        MunicipalityAuthority authority = MunicipalityAuthority.dncc,
        ReportSource source = ReportSource.citizen}) =>
    HazardReport(
        id: id,
        type: type,
        severity: severity,
        confidence: 0.8,
        latitude: 24.37 + shift,
        longitude: 88.6,
        timestamp: DateTime.utc(2025),
        status: status,
        authority: authority,
        source: source,
        // Phase 01 shared map fixtures represent synchronized server reports.
        uploaded: true,
        syncStatus: SyncStatus.synced,
        reporterId: 'private-reporter',
        witnessUids: ['private-witness']);

List<HazardReport> sample() => [
      report('1'),
      report('2', shift: 0.0001),
      report('3', shift: 0.0002, type: HazardType.roadCrack),
      report('4', shift: 0.01, type: HazardType.unknown, severity: 0),
      report('5', shift: 0.02, authority: MunicipalityAuthority.ccc),
      report('6', status: ComplaintStatus.pending),
      report('7', status: ComplaintStatus.repaired),
      report('8', source: ReportSource.dashcam),
      report('DEMO-90'),
    ];
