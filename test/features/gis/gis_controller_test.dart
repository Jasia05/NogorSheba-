import 'dart:async';

import 'package:flutter_application_1/features/gis/controllers/gis_controller.dart';
import 'package:flutter_application_1/features/gis/models/gis_analysis.dart';
import 'package:flutter_application_1/features/gis/services/dbscan_service.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Future<void> settle() => Future<void>.delayed(Duration.zero);
void main() {
  test('active citizen reports only, mixed types, no PII or mutations',
      () async {
    final reports = sample();
    final before = reports.map((p) => p.toJson().toString()).toList();
    final c = GisController(
        store: HazardStore(reports),
        auth: TestSession(citizen),
        session: citizen);
    addTearDown(c.dispose);
    await settle();
    final data = c.result!;
    expect(data.visible.map((p) => p.item.site.id),
        unorderedEquals(['1', '2', '3', '4', '5']));
    expect(data.zones.single.risk.types,
        {HazardType.openManhole: 2, HazardType.roadCrack: 1});
    expect(data.ranked.single.risk.additional, 3);
    expect(data.visible.toString(), isNot(contains('private-')));
    expect(reports.map((p) => p.toJson().toString()), before);
    expect(c.canOpen('6'), isFalse);
  });
  test('officer restricted to accepted active reports in own area', () async {
    final auth = TestSession(officer);
    final c = GisController(
        store: HazardStore(sample()),
        auth: auth,
        session: officer,
        authority: officer.authority);
    addTearDown(c.dispose);
    await settle();
    expect(c.result!.visible.length, 4);
    expect(c.canOpen('5'), isFalse);
    auth.change(const AppUser(
        id: 'o',
        displayName: 'O',
        role: UserRole.municipality,
        authority: MunicipalityAuthority.ccc));
    expect(c.result, isNull);
    expect(c.authorized, isFalse);
    auth.change(officer);
    expect(c.authorized, isFalse);
  });
  test('missing or mismatched session denied', () {
    for (final user in [
      null,
      citizen,
      const AppUser(id: 'o', displayName: 'O', role: UserRole.municipality)
    ]) {
      final c = GisController(
          store: HazardStore(sample()),
          auth: TestSession(user),
          session: user,
          authority: officer.authority);
      expect(c.authorized, isFalse);
      expect(c.result, isNull);
      c.dispose();
    }
  });
  test('duplicate IDs and invalid records cannot expose hidden details',
      () async {
    final rows = [
      report('x'),
      report('x', severity: 1),
      report('y', shift: double.nan),
      report('x', status: ComplaintStatus.pending)
    ];
    final c = GisController(
        store: HazardStore(rows), auth: TestSession(citizen), session: citizen);
    addTearDown(c.dispose);
    await settle();
    expect(c.result!.singles.single.item.severity, 5);
    expect(c.result!.rejected, 2);
    expect(c.canOpen('x'), isFalse);
  });
  test('pending changes avoid recomputation, repaired updates invalidate data',
      () async {
    final store = HazardStore(sample());
    final c = GisController(
        store: store, auth: TestSession(citizen), session: citizen);
    addTearDown(c.dispose);
    await settle();
    final old = c.result;
    store.addOrMerge(report('new', status: ComplaintStatus.pending),
        allowMerge: false);
    expect(identical(old, c.result), isTrue);
    store.updateStatus(store.all.firstWhere((r) => r.id == '1'),
        status: ComplaintStatus.repaired);
    expect(c.result, isNull);
    await settle();
    expect(c.result!.zones, isEmpty);
    expect(c.result!.visible, hasLength(4));
    expect(c.canOpen('1'), isFalse);
  });
  test(
      'old completion, account replacement and disposal reject in-flight results',
      () async {
    final store = HazardStore(sample());
    final auth = TestSession(citizen);
    final pending = <Completer<AnalysisResult>>[];
    final requests = <AnalysisInput>[];
    final c = GisController(
        store: store,
        auth: auth,
        session: citizen,
        execute: (req) {
          requests.add(req);
          pending.add(Completer());
          return pending.last.future;
        });
    store.addOrMerge(report('extra'), allowMerge: false);
    pending[1].complete(analyzeHazards(requests[1]));
    await settle();
    pending[0].complete(analyzeHazards(requests[0]));
    await settle();
    expect(c.result!.visible, hasLength(6));
    c.retry();
    auth.change(const AppUser(
        id: 'other', displayName: 'Other', role: UserRole.citizen));
    pending[2].complete(analyzeHazards(requests[2]));
    await settle();
    expect(c.result, isNull);
    c.dispose();
    auth.change(citizen);
  });
  testWidgets('rapid parameter changes debounce and dispose safely',
      (tester) async {
    var calls = 0;
    final c = GisController(
        store: HazardStore(sample()),
        auth: TestSession(citizen),
        session: citizen,
        execute: (req) async {
          calls++;
          return analyzeHazards(req);
        });
    await tester.pump();
    for (var i = 2; i <= 10; i++) {
      c.configure(GisSettings(points: i));
    }
    await tester.pump(const Duration(milliseconds: 239));
    expect(calls, 1);
    await tester.pump(const Duration(milliseconds: 2));
    expect(calls, 2);
    expect(c.result!.zones, isEmpty);
    c.configure(const GisSettings());
    c.dispose();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);
  });
  test('retry after computation failure', () async {
    var first = true;
    final c = GisController(
        store: HazardStore(sample()),
        auth: TestSession(citizen),
        session: citizen,
        execute: (r) async {
          if (first) {
            first = false;
            throw StateError('test');
          }
          return analyzeHazards(r);
        });
    addTearDown(c.dispose);
    await settle();
    expect(c.failed, isTrue);
    c.retry();
    await settle();
    expect(c.failed, isFalse);
    expect(c.result!.visible, hasLength(5));
  });
}
