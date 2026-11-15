import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/screens/my_reports_screen.dart';
import 'package:flutter_application_1/services/photo_storage.dart';
import 'package:flutter_application_1/state/app_navigation.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'package:flutter_application_1/state/hazard_persistence.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

import 'rbac_test.dart' show FakeAuthBackend;

/// Hive-এর মতো: JSON হিসেবে রাখে, তাই toJson/fromJson round-trip-ও যাচাই হয়।
class JsonMemoryPersistence implements HazardPersistence {
  final Map<String, Map<String, dynamic>> rows = {};

  @override
  Future<List<HazardReport>> loadAll() async =>
      [for (final j in rows.values) HazardReport.fromJson(j)];

  @override
  Future<void> saveAll(Iterable<HazardReport> reports) async {
    for (final r in reports) {
      rows[r.id] = r.toJson();
    }
  }

  @override
  Future<void> deleteAll(Iterable<String> ids) async =>
      ids.forEach(rows.remove);

  @override
  Future<HazardReport?> loadOne(String id) async {
    final j = rows[id];
    return j == null ? null : HazardReport.fromJson(j);
  }
}

HazardReport citizenReport(String id, String reporterId,
        {ComplaintStatus status = ComplaintStatus.pending,
        double lat = 23.7944}) =>
    HazardReport(
      id: id,
      type: HazardType.severePothole,
      severity: 4,
      confidence: 0.8,
      latitude: lat,
      longitude: 90.4143,
      timestamp: DateTime.now(),
      reporterId: reporterId,
      status: status,
    );

/// ছবি প্রসেসিং-এর পুরনো বাগ: State মেথডের ভেতরের closure Completer ধরে ফেলত।
class _FakeScreenState {
  final completer = Completer<void>(); // unsendable, State-এর মতো
  Future<Uint8List> process(Uint8List bytes) =>
      compressPhotoInBackground(bytes);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a saved pending report is on disk and in My Reports', () async {
    final disk = JsonMemoryPersistence();
    final store = HazardStore();
    await store.attachPersistence(disk);

    final r = citizenReport('CITIZEN-1', 'u-me');
    store.addOrMerge(r);
    expect(await store.isPersisted('CITIZEN-1'), isTrue);

    // অ্যাপ রিস্টার্টের মতো: ডিস্ক থেকে নতুন store
    final reloaded = HazardStore();
    await reloaded.attachPersistence(disk);
    final mine = reloaded.forReporter('u-me');
    expect(mine.map((h) => h.id), ['CITIZEN-1']);
    expect(mine.single.status.citizenLabel, 'Waiting for review');
    expect(reloaded.activeHazards, isEmpty,
        reason: 'pending reports stay off the public map');
  });

  test('My Reports shows every status; only the map filters', () {
    final store = HazardStore([
      for (final s in ComplaintStatus.values)
        citizenReport('C-${s.name}', 'u-me', status: s),
      citizenReport('OTHER', 'u-someone-else'),
    ]);
    expect(store.forReporter('u-me').length, ComplaintStatus.values.length);
    expect(store.activeHazards.map((h) => h.status),
        isNot(contains(ComplaintStatus.pending)));
  });

  test('a report merged into someone else\'s still shows in My Reports', () {
    final store = HazardStore([citizenReport('THEIRS', 'u-other')]);
    final result =
        store.addOrMerge(citizenReport('MINE', 'u-me', lat: 23.79441));
    expect(result.merged, isTrue);
    expect(store.forReporter('u-me').map((h) => h.id), ['THEIRS']);
    expect(store.forReporter('u-me').single.confirmationCount, 2);
    // confirmedBy survives a save/load
    final again = HazardReport.fromJson(result.report.toJson());
    expect(again.confirmedBy, ['u-me']);
  });

  testWidgets('My Reports lists the new pending report and highlights it',
      (tester) async {
    authController.attachBackend(FakeAuthBackend());
    await tester.runAsync(
        () => authController.signupCitizen('Me', 'me@example.com', '123456'));
    final uid = authController.currentUser!.id;

    hazardStore.addOrMerge(citizenReport('CITIZEN-NEW', uid),
        allowMerge: false);
    await tester.pumpWidget(testApp(const MyReportsScreen()));
    await tester.pump();

    expect(find.textContaining('CITIZEN-NEW'), findsOneWidget);
    expect(find.text('Waiting for review'), findsWidgets);
    expect(find.text('✓ Just submitted'), findsNothing);

    appNavigation.showMyReport('CITIZEN-NEW');
    await tester.pump();
    expect(find.text('✓ Just submitted'), findsOneWidget);
    expect(appNavigation.takeTabRequest(), AppNavigation.myReportsTab);

    hazardStore.removeReports(['CITIZEN-NEW']);
    await tester.runAsync(authController.logout);
  });

  testWidgets('My Reports searches and filters statuses together',
      (tester) async {
    authController.attachBackend(FakeAuthBackend());
    await tester.runAsync(() =>
        authController.signupCitizen('Me', 'filters@example.com', '123456'));
    final uid = authController.currentUser!.id;
    for (final (id, status) in [
      ('FILTER-PENDING', ComplaintStatus.pending),
      ('FILTER-WORKING', ComplaintStatus.inProgress),
      ('FILTER-DONE', ComplaintStatus.repaired),
    ]) {
      hazardStore.addOrMerge(
        citizenReport(id, uid, status: status),
        allowMerge: false,
      );
    }

    await tester.pumpWidget(testApp(const MyReportsScreen()));
    await tester.pump();

    await tester.enterText(
        find.byKey(const Key('my-reports-search')), 'FILTER-');
    await tester.pump();
    final repairedFilter =
        find.byKey(const ValueKey('my-reports-filter-repaired'));
    await tester.ensureVisible(repairedFilter);
    await tester.tap(repairedFilter);
    await tester.pump();
    expect(find.textContaining('FILTER-DONE'), findsOneWidget);
    expect(find.textContaining('FILTER-PENDING'), findsNothing);
    expect(find.textContaining('FILTER-WORKING'), findsNothing);

    await tester.enterText(
        find.byKey(const Key('my-reports-search')), 'FILTER-WORKING');
    await tester.pump();
    expect(find.textContaining('No reports match'), findsOneWidget);

    final allFilter = find.byKey(const ValueKey('my-reports-filter-all'));
    await tester.ensureVisible(allFilter);
    await tester.tap(allFilter);
    await tester.pump();
    expect(find.textContaining('FILTER-WORKING'), findsWidgets);
    await tester.runAsync(authController.logout);
  });

  test('photo compression from a State method does not capture the State',
      () async {
    final jpeg = img.encodeJpg(img.Image(width: 64, height: 48));
    final out = await _FakeScreenState().process(jpeg);
    expect(img.decodeJpg(out), isNotNull);
    // Report স্ক্রিনে আর সরাসরি Isolate.run নেই (closure State ধরে ফেলে)
    expect(
        File('lib/screens/citizen_report_screen.dart')
            .readAsStringSync()
            .contains('Isolate.run('),
        isFalse);
  });
}
