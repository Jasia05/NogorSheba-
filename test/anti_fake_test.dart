import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/config/app_constants.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/services/photo_hash.dart';
import 'package:flutter_application_1/services/report_integrity.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_application_1/state/submission_log.dart';

HazardReport report(String id,
        {String reporter = 'alice',
        ComplaintStatus status = ComplaintStatus.pending,
        String? hash,
        int severity = 4,
        DateTime? at}) =>
    HazardReport(
      id: id,
      type: HazardType.severePothole,
      severity: severity,
      confidence: 0.8,
      latitude: 23.7900,
      longitude: 90.4100,
      timestamp: at ?? DateTime.now(),
      reporterId: reporter,
      status: status,
      photoHash: hash,
    );

/// বান্ডেল করা আসল গর্তের ছবি (CC0) ও তার পরিবর্তিত রূপ।
final Uint8List pothole =
    File('assets/test/pothole_test.jpg').readAsBytesSync();
Uint8List variant(img.Image Function(img.Image) f, {int quality = 85}) =>
    img.encodeJpg(f(img.decodeJpg(pothole)!), quality: quality);

class FakeBackend implements SyncBackend {
  final created = <String>[];
  final witnesses = <String>[];
  final photos = <String>[];
  List<({String id, String hash})> serverHashes = [];
  bool denyWitness = false;

  @override
  String? get currentUid => 'bob';
  @override
  Future<void> createReport(HazardReport r) async => created.add(r.id);
  @override
  Future<void> addWitness(HazardReport r, WitnessRecord w) async {
    if (denyWitness) throw Exception('[cloud_firestore/permission-denied]');
    witnesses.add('${r.id}:${w.uid}');
  }

  @override
  Future<List<({String id, String hash})>> findPhotosByHash(String h) async =>
      serverHashes;
  @override
  Future<Uint8List?> downloadPhoto(String url) async => null;
  @override
  Stream<void> watchMyReports(String uid) => const Stream.empty();
  final deletedPhotos = <String>[];
  @override
  Future<void> deletePhoto(String url) async => deletedPhotos.add(url);
  @override
  Future<void> addConfirmations(HazardReport r, int count) async {}
  @override
  Future<void> pushStatus(HazardReport r) async {}
  @override
  Future<String> uploadPhoto(String localPath,
      {required String photoId,
      required String reportId,
      required String kind}) async {
    photos.add(photoId);
    return '$kFirestorePhotoScheme$photoId';
  }

  @override
  Future<void> setPhotoUrls(HazardReport r,
      {String? photoUrl,
      String? afterRepairPhotoUrl,
      String? reopenPhotoUrl}) async {}
  final verdicts = <String>[];
  @override
  Future<void> pushVerdict(HazardReport r) async =>
      verdicts.add('${r.id}:${r.fixVerdict}');
  @override
  Future<void> setAddress(HazardReport r) async {}
  @override
  Future<({List<HazardReport> reports, int? newestMicros})> pullSince(
          int? since) async =>
      (reports: <HazardReport>[], newestMicros: null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('photo hash (dHash)', () {
    final hash = dHashJpeg(pothole);

    test('same photo, resized / recompressed / brighter → near-identical', () {
      expect(hammingDistance(hash, dHashJpeg(pothole)), 0);
      for (final v in [
        variant((i) => img.copyResize(i, width: i.width ~/ 2), quality: 60),
        variant((i) => img.adjustColor(i, brightness: 1.1)),
        variant((i) => i, quality: 40),
      ]) {
        expect(hammingDistance(hash, dHashJpeg(v)),
            lessThanOrEqualTo(kDuplicatePhotoMaxBits));
      }
    });

    test('a different photo is far apart', () {
      for (final v in [
        variant((i) => img.flipHorizontal(i)),
        variant((i) => img.copyCrop(i,
            x: 0, y: 0, width: i.width ~/ 2, height: i.height ~/ 2)),
      ]) {
        expect(hammingDistance(hash, dHashJpeg(v)),
            greaterThan(kDuplicatePhotoMaxBits));
      }
    });

    test('bands: ≤3 differing bits always share a band', () {
      const h = '0123456789abcdef';
      const flipped = '0123556789abcdee'; // 2 bits differ, 2 bands differ
      expect(hashBands(h), ['0:0123', '1:4567', '2:89ab', '3:cdef']);
      expect(hashBands(h).toSet().intersection(hashBands(flipped).toSet()),
          isNotEmpty);
    });

    test('duplicate search finds the reused photo, ignores others', () {
      final reports = [
        report('X', hash: dHashJpeg(variant((i) => img.flipHorizontal(i)))),
        report('Y', hash: hash),
        report('Z'),
      ];
      expect(findDuplicatePhoto(reports, hash)?.id, 'Y');
      expect(findDuplicatePhoto(reports, hash, excludeId: 'Y'), isNull);
    });
  });

  group('capture checks', () {
    final now = DateTime(2026, 10, 20, 12);
    test('photo older than 10 min is rejected', () {
      expect(photoAgeProblem(now.subtract(const Duration(minutes: 3)), now),
          isNull);
      expect(photoAgeProblem(now.subtract(const Duration(minutes: 11)), now),
          contains('11 min old'));
      expect(photoAgeProblem(null, now), isNotNull);
      expect(photoAgeProblem(now.add(const Duration(minutes: 30)), now),
          contains('future'));
    });

    test('GPS worse than 50 m is rejected', () {
      expect(gpsAccuracyProblem(12), isNull);
      expect(gpsAccuracyProblem(50), isNull);
      expect(gpsAccuracyProblem(51), contains('±51 m'));
      expect(gpsAccuracyProblem(null), isNotNull);
    });
  });

  test('daily limit: 10 per rolling 24 h, recorded per user', () async {
    final now = DateTime.now();
    for (var i = 0; i < 9; i++) {
      await SubmissionLog.record('alice', now.subtract(Duration(hours: i)));
    }
    await SubmissionLog.record(
        'alice', now.subtract(const Duration(hours: 30)));
    expect(await SubmissionLog.limitProblem('alice'), isNull);
    await SubmissionLog.record('alice', now);
    expect(await SubmissionLog.limitProblem('alice'), contains('Daily limit'));
    expect(await SubmissionLog.limitProblem('bob'), isNull);
    // ২৪ ঘণ্টার পুরোনোগুলো মুছে যায়
    expect((await SubmissionLog.load('alice')).length, kMaxReportsPerDay);
  });

  test('future and expired timestamps are outside the rolling 24-hour window',
      () async {
    final now = DateTime(2026, 10, 20, 12);
    expect(
      submissionsInLastDay([
        now.subtract(const Duration(hours: 23, minutes: 59)),
        now.subtract(const Duration(hours: 24)),
        now.subtract(const Duration(hours: 25)),
        now.add(const Duration(minutes: 1)),
      ], now),
      1,
    );
    expect(
      dailyLimitProblem(
        List.filled(kMaxReportsPerDay, now.add(const Duration(minutes: 1))),
        now,
      ),
      isNull,
    );

    await SubmissionLog.record(
        'clock-skew', now.add(const Duration(minutes: 1)));
    await SubmissionLog.record('clock-skew', now);
    expect(await SubmissionLog.load('clock-skew'), [
      now.add(const Duration(minutes: 1)),
      now,
    ]);
    expect(await SubmissionLog.limitProblem('clock-skew', now: now), isNull);
  });

  group('I see it too', () {
    String? check(HazardReport r, String uid, {double dLat = 0.0003}) =>
        seeItTooProblem(r,
            uid: uid,
            userLat: r.latitude + dLat,
            userLng: r.longitude,
            accuracy: 10);

    test('another user within 100 m can confirm pending or accepted', () {
      expect(check(report('R'), 'bob'), isNull); // ~33 m
      expect(check(report('R', status: ComplaintStatus.inProgress), 'bob'),
          isNull);
    });

    test('blocked: own report, repaired, too far, weak GPS, already done', () {
      expect(check(report('R'), 'alice'), contains('yourself'));
      expect(check(report('R', status: ComplaintStatus.repaired), 'bob'),
          contains('open'));
      expect(check(report('R'), 'bob', dLat: 0.002), contains('m away'));
      expect(
          seeItTooProblem(report('R'),
              uid: 'bob', userLat: 23.79, userLng: 90.41, accuracy: 80),
          contains('±80 m'));
      final r = report('R')..witnessUids.add('bob');
      expect(check(r, 'bob'), contains('already'));
    });

    test('store counts each user once and keeps it through a server pull', () {
      final r = report('R')..uploaded = true;
      final store = HazardStore([r]);
      final w = WitnessRecord(
          uid: 'bob', at: DateTime.now(), latitude: 23.79, longitude: 90.41);
      expect(store.addWitness(r, w), isTrue);
      expect(store.addWitness(r, w), isFalse);
      expect(r.witnessCount, 1);
      expect(r.hasPendingChanges, isTrue);

      // সার্ভার থেকে পুরোনো কপি (bob ছাড়া) এলেও bob-এর না-পাঠানো confirmation থাকে
      store.applyRemote([
        report('R')
          ..uploaded = true
          ..witnessUids = ['carol']
      ]);
      final merged = store.all.single;
      expect(merged.witnessUids.toSet(), {'carol', 'bob'});
      expect(merged.pendingWitness?.uid, 'bob');

      final again = HazardReport.fromJson(merged.toJson());
      expect(again.pendingWitness?.uid, 'bob');
      expect(again.witnessUids.toSet(), {'carol', 'bob'});
    });
  });

  test('priority: severity first, then people, then age', () {
    final now = DateTime(2026, 10, 20);
    final minor = report('A', severity: 2, at: now);
    final severe = report('B', severity: 5, at: now);
    final confirmed = report('C', severity: 2, at: now)
      ..witnessUids.addAll(['x', 'y', 'z']);
    final old =
        report('D', severity: 2, at: now.subtract(const Duration(days: 10)));
    final sorted = [minor, severe, confirmed, old]..sort((a, b) =>
        priorityScore(b, now: now).compareTo(priorityScore(a, now: now)));
    expect(sorted.map((r) => r.id), ['B', 'C', 'D', 'A']);
  });

  group('sync', () {
    test('pushes the witness, uploads the photo, flags a reused photo',
        () async {
      const hash = '0123456789abcdef';
      final mine = report('NEW', reporter: 'bob', hash: hash)
        ..photoCheck = 'local';
      final theirs = report('OLD')..uploaded = true;
      final store = HazardStore([mine, theirs]);
      final backend = FakeBackend()
        ..serverHashes = [(id: 'SERVER-1', hash: '0123456789abcdee')];
      final sync = SyncService(store, backend);
      store.addWitness(
          theirs,
          WitnessRecord(
              uid: 'bob',
              at: DateTime.now(),
              latitude: 23.79,
              longitude: 90.41));

      expect(await sync.syncNow(), isTrue);
      expect(backend.created, ['NEW']);
      expect(mine.duplicatePhotoOf, 'SERVER-1');
      expect(mine.photoCheck, 'online');
      expect(backend.witnesses, ['OLD:bob']);
      expect(theirs.pendingWitness, isNull);
      expect(store.pendingSync, isEmpty);
    });

    test('server refuses a witness → dropped, not retried forever', () async {
      final r = report('OLD')..uploaded = true;
      final store = HazardStore([r]);
      final backend = FakeBackend()..denyWitness = true;
      store.addWitness(
          r,
          WitnessRecord(
              uid: 'bob',
              at: DateTime.now(),
              latitude: 23.79,
              longitude: 90.41));
      expect(await SyncService(store, backend).syncNow(), isFalse);
      expect(r.pendingWitness, isNull);
      expect(r.witnessUids, isEmpty);
    });
  });
}
