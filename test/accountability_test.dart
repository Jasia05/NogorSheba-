import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/services/accountability.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

import 'anti_fake_test.dart' show FakeBackend;

final t0 = DateTime(2026, 10, 1, 9);

HazardReport report(String id,
        {MunicipalityAuthority authority = MunicipalityAuthority.dncc,
        DateTime? at}) =>
    HazardReport(
      id: id,
      type: HazardType.openManhole,
      severity: 5,
      confidence: 0.8,
      latitude: 23.7900,
      longitude: 90.4100,
      timestamp: at ?? t0,
      reporterId: 'alice',
      authority: authority,
    );

RepairProof proof(DateTime at, {double dLat = 0.0001}) => RepairProof(
    photoPath: '/tmp/proof.jpg',
    photoAt: at,
    latitude: 23.79 + dLat,
    longitude: 90.41,
    accuracy: 8);

/// গ্রহণ (t0 + acceptDays) → মেরামত (t0 + repairDays)
HazardReport repairedReport(String id, HazardStore store,
    {int acceptDays = 1,
    int repairDays = 4,
    MunicipalityAuthority? authority}) {
  final r = report(id, authority: authority ?? MunicipalityAuthority.dncc);
  store.loadDemoData([r]);
  store.updateStatus(r,
      status: ComplaintStatus.inProgress,
      officerId: 'off1',
      now: t0.add(Duration(days: acceptDays)));
  store.updateStatus(r,
      status: ComplaintStatus.repaired,
      proof: proof(t0.add(Duration(days: repairDays))),
      officerId: 'off1',
      now: t0.add(Duration(days: repairDays)));
  return r;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('status changes build a dated timeline; repair time = proof photo time',
      () {
    final store = HazardStore();
    final r = repairedReport('R', store);
    expect(timelineOf(r).map((e) => e.kind), [
      StatusEvent.submitted,
      StatusEvent.accepted,
      StatusEvent.repaired,
    ]);
    expect(r.acceptedAt, t0.add(const Duration(days: 1)));
    expect(r.resolvedAt, t0.add(const Duration(days: 4)));
    expect(r.repairAccuracy, 8);
    expect(r.afterRepairPhotoPath, '/tmp/proof.jpg');
    expect(daysOpen(r, t0.add(const Duration(days: 30))), 4);

    // পুরোনো রিপোর্ট (ইতিহাস নেই) — যা জানা আছে তা থেকে
    final legacy = report('L')
      ..status = ComplaintStatus.repaired
      ..resolvedAt = t0.add(const Duration(days: 2));
    expect(timelineOf(legacy).map((e) => e.kind),
        [StatusEvent.submitted, StatusEvent.repaired]);
  });

  test('repair proof must be fresh, accurate and within 50 m', () {
    final r = report('R');
    String? check({double dLat = 0.0001, double acc = 8, int ageMin = 1}) =>
        repairProofProblem(r,
            latitude: 23.79 + dLat,
            longitude: 90.41,
            accuracy: acc,
            photoAt: t0.subtract(Duration(minutes: ageMin)),
            now: t0);
    expect(check(), isNull); // ~11 m
    expect(check(dLat: 0.001), contains('m from the reported spot')); // ~111 m
    expect(check(acc: 70), contains('±70 m'));
    expect(check(ageMin: 15), contains('min old'));
    expect(
        repairProofProblem(r,
            latitude: null,
            longitude: null,
            accuracy: null,
            photoAt: null,
            now: t0),
        contains('after-repair photo'));
  });

  group('Is it really fixed?', () {
    test('reporter can answer for 7 days, then it counts as fixed', () {
      final store = HazardStore();
      final r = repairedReport('R', store);
      final repairedAt = r.resolvedAt!;
      expect(canAnswerFix(r, 'alice', repairedAt.add(const Duration(days: 6))),
          isTrue);
      expect(canAnswerFix(r, 'bob', repairedAt), isFalse);
      expect(fixOutcome(r, repairedAt.add(const Duration(days: 8))),
          FixOutcome.autoConfirmed);
      expect(canAnswerFix(r, 'alice', repairedAt.add(const Duration(days: 8))),
          isFalse);
    });

    test('Yes → confirmed', () {
      final store = HazardStore();
      final r = repairedReport('R', store);
      store.confirmFix(r, 'alice');
      expect(fixOutcome(r, DateTime.now()), FixOutcome.confirmed);
      expect(r.verdictDirty, isTrue);
      expect(timelineOf(r).last.kind, StatusEvent.fixConfirmed);
    });

    test('No → reopened as accepted, flagged and back on the map', () {
      final store = HazardStore();
      final r = repairedReport('R', store);
      expect(r.isOnMap, isFalse);
      store.reopenFix(r, 'alice',
          comment: 'still open', photoPath: '/tmp/x.jpg');
      expect(r.status, ComplaintStatus.inProgress);
      expect(r.reopenCount, 1);
      expect(r.wasReopened, isTrue);
      expect(r.isOnMap, isTrue);
      expect(r.needsReopenPhotoUpload, isTrue);
      // officer আবার মেরামত করলে নতুন উত্তর লাগে
      store.updateStatus(r,
          status: ComplaintStatus.repaired, proof: proof(DateTime.now()));
      expect(r.fixVerdict, isNull);
      expect(canAnswerFix(r, 'alice', DateTime.now()), isTrue);
      expect(timelineOf(r).map((e) => e.kind).toList().sublist(3), [
        StatusEvent.reopened,
        StatusEvent.repaired,
      ]);
    });

    test('server refusal undoes the answer locally', () async {
      final store = HazardStore();
      final r = repairedReport('R', store)
        ..uploaded = true
        ..statusDirty = false;
      store.reopenFix(r, 'alice');
      final backend = _RefusingVerdicts();
      expect(await SyncService(store, backend).syncNow(), isFalse);
      expect(r.status, ComplaintStatus.repaired);
      expect(r.reopenCount, 0);
      expect(r.fixVerdict, isNull);
      expect(r.history.last.kind, StatusEvent.repaired);
    });
  });

  test('server pull keeps an unsent answer and merges both histories', () {
    final store = HazardStore();
    final r = repairedReport('R', store)
      ..uploaded = true
      ..statusDirty = false;
    store.confirmFix(r, 'alice');
    final remote = HazardReport.fromJson(r.toJson())
      ..fixVerdict = null
      ..verdictDirty = false
      ..history = r.history.sublist(0, 2); // সার্ভারে এখনও মেরামতের আগের ইতিহাস
    store.applyRemote([remote]);
    final merged = store.all.single;
    expect(merged.fixVerdict, 'confirmed');
    expect(merged.verdictDirty, isTrue);
    expect(merged.history.map((e) => e.kind), [
      StatusEvent.accepted,
      StatusEvent.repaired,
      StatusEvent.fixConfirmed,
    ]);
    // JSON round-trip
    final again = HazardReport.fromJson(merged.toJson());
    expect(again.history.length, 3);
    expect(again.repairLatitude, merged.repairLatitude);
  });

  test('scorecard: average days, reopened, fixes that held, oldest open', () {
    final store = HazardStore();
    final a = repairedReport('A', store, acceptDays: 1, repairDays: 3); // 2 d
    final b = repairedReport('B', store, acceptDays: 2, repairDays: 8); // 6 d
    store.confirmFix(a, 'alice');
    store.reopenFix(b, 'alice'); // ব্যর্থ মেরামত
    final open1 = report('C', at: t0.subtract(const Duration(days: 20)));
    final open2 = report('D', at: t0.subtract(const Duration(days: 5)));
    final other = report('E', authority: MunicipalityAuthority.dscc);
    store.loadDemoData([open1, open2, other]);

    final s = scoreFor(MunicipalityAuthority.dncc, store.all, t0);
    expect(s.total, 4);
    expect(s.repaired, 1); // B আবার খোলা
    expect(s.avgDaysToRepair, closeTo(2, 0.01));
    expect(s.reopened, 1);
    expect(s.fixConfirmedPct, closeTo(50, 0.01)); // ১ সফল, ১ আবার খোলা
    expect(s.oldestOpen.map((r) => r.id).take(2), ['C', 'D']);
    expect(scoreFor(MunicipalityAuthority.ccc, store.all, t0).avgDaysToRepair,
        isNull);
  });
}

class _RefusingVerdicts extends FakeBackend {
  @override
  Future<void> pushVerdict(HazardReport r) async =>
      throw Exception('[cloud_firestore/permission-denied]');
}
