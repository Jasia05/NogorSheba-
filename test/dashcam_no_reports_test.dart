import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/recent_detection.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/services/dashcam_recorder.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_application_1/state/legacy_dashcam_migration.dart';
import 'package:flutter_application_1/state/recent_detections_store.dart';

HazardReport report(String id,
        {ReportSource source = ReportSource.citizen,
        ComplaintStatus status = ComplaintStatus.pending}) =>
    HazardReport(
      id: id,
      type: HazardType.severePothole,
      severity: 4,
      confidence: 0.9,
      latitude: 23.79,
      longitude: 90.41,
      timestamp: _yesterday,
      reporterId: 'me',
      source: source,
      status: status,
    );

/// আজকের সাপেক্ষে (Recent detections ৭ দিনের পুরোনো নিজে মুছে ফেলে, তাই নির্দিষ্ট তারিখ চলবে না)।
final DateTime _yesterday = DateTime.now().subtract(const Duration(days: 1));

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('recent'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('a dashcam detection alone never creates a report', () async {
    final reports = HazardStore();
    final recent = RecentDetectionsStore(photoDir: tmp.path);
    final recorder = DashcamRecorder(recent);
    final t0 = DateTime(_yesterday.year, _yesterday.month, _yesterday.day, 9);

    Future<RecentDetection?> confirm(HazardType type, DateTime at) =>
        recorder.onConfirmed(
          type: type,
          severity: 5,
          confidence: 0.8,
          detections: const [AiDetection('Open_Manhole', 0.8, .3, .5, .2, .2)],
          latitude: 23.79,
          longitude: 90.41,
          gpsAccuracy: 8,
          speedKmh: 35,
          snapshot: () async => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
          now: at,
        );

    expect(await confirm(HazardType.openManhole, t0), isNotNull);
    // same hazard type again within the cooldown → not duplicated
    expect(
        await confirm(
            HazardType.openManhole, t0.add(const Duration(seconds: 5))),
        isNull);
    expect(
        await confirm(
            HazardType.severePothole, t0.add(const Duration(seconds: 6))),
        isNotNull);

    expect(reports.all, isEmpty,
        reason: 'no report may be created by the dashcam');
    expect(reports.pendingSync, isEmpty);
    expect(reports.activeHazards, isEmpty);
    expect(recent.items.map((d) => d.type),
        [HazardType.severePothole, HazardType.openManhole]);
    expect(File(recent.items.last.photoPath!).existsSync(), isTrue);
  });

  test('dashcam code has no path to the report store', () {
    for (final path in [
      'lib/screens/live_dashcam_screen.dart',
      'lib/services/dashcam_recorder.dart',
    ]) {
      final code = File(path).readAsStringSync();
      for (final forbidden in [
        'hazardStore',
        'addOrMerge',
        "state/hazard_store.dart",
        'ReportSource.dashcam',
      ]) {
        expect(code.contains(forbidden), isFalse,
            reason: '$path uses $forbidden');
      }
    }
  });

  test('map, sync and officer dashboard only get user-submitted reports', () {
    final legacy = report('DASHCAM-1',
        source: ReportSource.dashcam, status: ComplaintStatus.inProgress);
    final accepted = report('CITIZEN-1', status: ComplaintStatus.inProgress);
    final pending = report('CITIZEN-2');
    final store = HazardStore([legacy, accepted, pending]);

    expect(store.activeHazards, [accepted],
        reason: 'map: accepted citizen reports only');
    expect(store.forAuthority(MunicipalityAuthority.dncc),
        isNot(contains(legacy)));
    expect(store.forReporter('me'), isNot(contains(legacy)));
    expect(store.pendingSync, isNot(contains(legacy)),
        reason: 'never uploaded');
    expect(store.legacyDashcamReports, [legacy]);

    // a dashcam report already in Firestore is not imported
    final fresh = HazardStore();
    fresh.applyRemote([
      report('DASHCAM-2', source: ReportSource.dashcam)..uploaded = true,
      report('CITIZEN-3')..uploaded = true,
    ]);
    expect(fresh.all.map((r) => r.id), ['CITIZEN-3']);
  });

  test('recent detections expire after 7 days, dismiss and clear delete photos',
      () async {
    final recent = RecentDetectionsStore(photoDir: tmp.path);
    RecentDetection item(String id, DateTime t) => RecentDetection(
        id: id,
        time: t,
        type: HazardType.roadCrack,
        severity: 2,
        confidence: .7);
    final now = DateTime.now();
    final jpeg = Uint8List.fromList([1, 2, 3]);
    // an 8-day-old item is purged as soon as anything is added
    await recent.add(item('old', now.subtract(const Duration(days: 8))),
        jpeg: jpeg);
    final keep = await recent
        .add(item('keep', now.subtract(const Duration(days: 2))), jpeg: jpeg);
    await recent.add(item('dismiss', now), jpeg: jpeg);
    expect(recent.items.map((d) => d.id), ['dismiss', 'keep']);
    expect(File('${tmp.path}/old.jpg').existsSync(), isFalse);

    // six days later the 2-day-old item is past 7 days
    expect(await recent.purgeExpired(now: now.add(const Duration(days: 6))), 1);
    expect(recent.items.map((d) => d.id), ['dismiss']);
    expect(File(keep.photoPath!).existsSync(), isFalse);

    await recent.add(item('another', now), jpeg: jpeg);
    await recent.remove('dismiss');
    expect(File('${tmp.path}/dismiss.jpg').existsSync(), isFalse);
    expect(recent.items.single.id, 'another');

    await recent.clearAll();
    expect(recent.items, isEmpty);
    expect(File('${tmp.path}/another.jpg').existsSync(), isFalse);
  });

  test('old auto-created dashcam reports move to Recent detections', () async {
    final photo = File('${tmp.path}/legacy.jpg')..writeAsBytesSync([1, 2, 3]);
    final legacy = report('DASHCAM-OLD', source: ReportSource.dashcam)
      ..photoPath = photo.path;
    final mine = report('CITIZEN-1');
    final reports = HazardStore([legacy, mine]);
    final recent = RecentDetectionsStore(photoDir: '${tmp.path}/recent')
      ..photoDir = (Directory('${tmp.path}/recent')..createSync()).path;

    expect(await moveLegacyDashcamReportsToRecent(reports, recent), 1);
    expect(reports.all.map((r) => r.id), ['CITIZEN-1']);
    final moved = recent.items.single;
    expect([moved.id, moved.type, moved.severity],
        ['DASHCAM-OLD', HazardType.severePothole, 4]);
    expect(File(moved.photoPath!).readAsBytesSync(), [1, 2, 3]);
    expect(photo.existsSync(), isFalse);
    // running again changes nothing
    expect(await moveLegacyDashcamReportsToRecent(reports, recent), 0);
    expect(recent.items.length, 1);
  });
}
