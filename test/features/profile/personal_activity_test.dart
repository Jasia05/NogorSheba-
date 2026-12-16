import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/profile/services/personal_activity.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

HazardReport record(String id,
        {String? uid = 'a',
        ComplaintStatus status = ComplaintStatus.pending,
        ReportSource source = ReportSource.citizen,
        double? ai}) =>
    HazardReport(
        id: id,
        reporterId: uid,
        source: source,
        status: status,
        type: HazardType.severePothole,
        severity: 4,
        confidence: 0.9,
        aiConfidence: ai,
        latitude: 0,
        longitude: 0,
        timestamp: DateTime.utc(2025));
void main() {
  PersonalActivity stats(List<HazardReport> input) =>
      PersonalActivity('a', input);
  test('empty store and signed-out lookups yield zero', () {
    expect(stats([]).authored, 0);
    expect(PersonalActivity('', [record('1', uid: '')]).authored, 0);
  });
  test('authorship requires exact UID and non-empty record ID', () {
    expect(
        stats([record('1', uid: 'ab'), record('2', uid: null), record('')])
            .authored,
        0);
  });
  test('demo and dashcam never counted', () {
    expect(
        stats([record('DEMO-1'), record('2', source: ReportSource.dashcam)])
            .authored,
        0);
  });
  test('count unique IDs once across all statuses', () {
    final s = stats([
      record('1'),
      record('1'),
      record('2', status: ComplaintStatus.inProgress),
      record('3', status: ComplaintStatus.repaired)
    ]);
    expect([s.authored, s.pending, s.inProgress, s.repaired], [3, 1, 1, 1]);
  });
  test('support is a distinct contribution despite forReporter membership', () {
    final store =
        HazardStore([record('a'), record('b', uid: 'b')..confirmedBy.add('a')]);
    expect(store.forReporter('a'), hasLength(2));
    final s = stats(store.all);
    expect([s.authored, s.supported], [1, 1]);
  });
  test('count witnesses once and exclude other users', () {
    final r = record('1', uid: 'b')..witnessUids.addAll(['a', 'a']);
    final s = stats([r, r, record('2', uid: 'b')..witnessUids.add('c')]);
    expect([s.witnessed, s.authored, s.pending], [1, 0, 0]);
  });
  test('reopened repair with previous resolution uses current status', () {
    final r = record('1', status: ComplaintStatus.inProgress)
      ..resolvedAt = DateTime.now()
      ..reopenCount = 1
      ..fixVerdict = 'reopened';
    final s = stats([r]);
    expect([s.repaired, s.inProgress, s.confirmed], [0, 1, 0]);
  });
  test('acceptance, assessment and confirmed repair are independent', () {
    final s = stats([
      record('1')..acceptedAt = DateTime.now(),
      record('2', ai: .7),
      record('3', status: ComplaintStatus.repaired)..fixVerdict = 'confirmed'
    ]);
    expect([s.accepted, s.assessed, s.confirmed], [1, 1, 1]);
  });
  test('synced, queued and failed authored groups are separate', () {
    final s = stats([
      record('1')..syncStatus = SyncStatus.failed,
      record('2'),
      record('3')
        ..uploaded = true
        ..syncStatus = SyncStatus.synced,
      record('4', uid: 'b')
    ]);
    expect([s.waiting, s.failed], [1, 1]);
  });
}
