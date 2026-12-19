import 'package:flutter_application_1/features/analytics/models/analytics_data.dart';
import 'package:flutter_application_1/features/analytics/services/metrics.dart';
import 'package:flutter_application_1/models/hazard_model.dart';

export 'package:flutter_application_1/features/analytics/models/analytics_data.dart';
export 'package:flutter_application_1/features/analytics/services/metrics.dart';
export 'package:flutter_application_1/models/hazard_model.dart';
export 'package:flutter_application_1/features/analytics/services/report_view.dart';

final now = DateTime.utc(2026, 4, 15, 6);
final jan = DateTime.utc(2026, 1, 10, 2);
const citizen =
    AppUser(id: 'a', displayName: 'Citizen', role: UserRole.citizen);
AppUser officer(MunicipalityAuthority a) => AppUser(
    id: 'officer',
    displayName: 'Officer',
    role: UserRole.municipality,
    authority: a);
HazardReport report(int i,
        {String? uid = 'a',
        MunicipalityAuthority authority = MunicipalityAuthority.dncc,
        ComplaintStatus status = ComplaintStatus.pending,
        DateTime? submitted,
        DateTime? resolved,
        DateTime? accepted,
        DateTime? deadline,
        int severity = 2,
        HazardType type = HazardType.roadCrack,
        bool local = false,
        String? id,
        ReportSource source = ReportSource.citizen,
        List<StatusEvent>? events,
        int reopens = 0}) =>
    HazardReport(
        id: id ?? 'R-$i',
        reporterId: uid,
        authority: authority,
        type: type,
        severity: severity,
        confidence: .8,
        latitude: 23.881234,
        longitude: 90.121234,
        timestamp: submitted ?? jan,
        status: status,
        acceptedAt: accepted,
        resolvedAt: resolved,
        estimatedCompletion: deadline,
        source: source,
        history: events,
        reopenCount: reopens,
        uploaded: !local,
        syncStatus: local ? SyncStatus.pending : SyncStatus.synced,
        description: 'private-person@example.test',
        address: 'Secret house',
        streetName: 'Secret street',
        ward: 'Private ward',
        photoPath: null);
Analysis analyze(List<HazardReport> records,
        {AppUser user = citizen, Selection selection = const Selection()}) =>
    Analysis(Scope.select(user, user.id, records, now), selection, now);
List<HazardReport> sample() => [
      report(1, deadline: jan.add(const Duration(days: 4))),
      report(2,
          status: ComplaintStatus.inProgress,
          severity: 5,
          type: HazardType.openManhole,
          reopens: 1,
          events: [
            StatusEvent(StatusEvent.repaired, DateTime.utc(2026, 2)),
            StatusEvent(StatusEvent.reopened, DateTime.utc(2026, 3))
          ]),
      report(3,
          authority: MunicipalityAuthority.rhd,
          status: ComplaintStatus.repaired,
          resolved: DateTime.utc(2026, 4),
          accepted: DateTime.utc(2026, 2),
          type: HazardType.waterloggedRoad),
      report(4, local: true),
      report(5, uid: 'other', authority: MunicipalityAuthority.ccc)
    ];
