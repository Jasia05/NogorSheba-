import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/screens/privacy_screen.dart';
import 'package:flutter_application_1/services/account_deletion.dart';
import 'package:flutter_application_1/services/photo_privacy.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

import 'anti_fake_test.dart' show FakeBackend;
import 'test_app.dart';

HazardReport report(String id,
        {String reporter = 'me',
        ComplaintStatus status = ComplaintStatus.pending,
        bool uploaded = true}) =>
    HazardReport(
      id: id,
      type: HazardType.openManhole,
      severity: 5,
      confidence: 0.8,
      latitude: 23.79,
      longitude: 90.41,
      timestamp: DateTime(2026, 10, 1),
      reporterId: reporter,
      status: status,
      description: 'my complaint',
    )..uploaded = uploaded;

/// বিস্তারিত (উচ্চ-ফ্রিকোয়েন্সি) নকশার ছবি — ঝাপসা হলে বৈচিত্র্য কমে যায়।
Uint8List checkerJpeg() {
  final im = img.Image(width: 200, height: 200);
  for (var y = 0; y < 200; y++) {
    for (var x = 0; x < 200; x++) {
      final on = ((x ~/ 4) + (y ~/ 4)).isEven;
      im.setPixelRgb(x, y, on ? 255 : 0, on ? 255 : 0, on ? 255 : 0);
    }
  }
  return img.encodeJpg(im, quality: 95);
}

double variance(img.Image im, int x0, int y0, int w, int h) {
  final v = <double>[];
  for (var y = y0; y < y0 + h; y++) {
    for (var x = x0; x < x0 + w; x++) {
      v.add(img.getLuminance(im.getPixel(x, y)).toDouble());
    }
  }
  final mean = v.reduce((a, b) => a + b) / v.length;
  return v.map((e) => (e - mean) * (e - mean)).reduce((a, b) => a + b) /
      v.length;
}

class FakePrivacy implements PrivacyBackend {
  final calls = <String>[];
  bool wrongPassword = false;
  @override
  Future<void> reauthenticate(String password) async {
    calls.add('reauth');
    if (wrongPassword) throw Exception('wrong-password');
  }

  @override
  Future<void> deleteReport(HazardReport r) async =>
      calls.add('delete ${r.id}');
  @override
  Future<void> anonymizeReport(HazardReport r) async =>
      calls.add('anonymize ${r.id}');
  @override
  Future<void> removeWitness(HazardReport r, String uid) async =>
      calls.add('unwitness ${r.id}');
  @override
  Future<void> deleteUserStats(String uid) async => calls.add('stats');
  @override
  Future<void> deleteAuthUser() async => calls.add('auth');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('blurring', () {
    test('only the chosen area is blurred, and irreversibly', () {
      final src = checkerJpeg();
      final out = img.decodeJpg(
          redactJpeg(src, const [BlurRegion(0.25, 0.25, 0.3, 0.3)]))!;
      final before = img.decodeJpg(src)!;
      // ঝাপসা অংশে নকশা প্রায় নেই
      expect(variance(out, 60, 60, 40, 40),
          lessThan(variance(before, 60, 60, 40, 40) * 0.1));
      // দূরের কোণ প্রায় অপরিবর্তিত
      expect(variance(out, 160, 160, 30, 30),
          greaterThan(variance(before, 160, 160, 30, 30) * 0.8));
    });

    test('padding grows the box but stays inside the photo', () {
      final r = const BlurRegion(0.9, 0.0, 0.2, 0.1).padded(0.5);
      expect(r.x + r.w, lessThanOrEqualTo(1.0));
      expect(r.y, 0.0);
      expect(r.w, greaterThan(0.1));
    });
  });

  group('account deletion', () {
    test(
        'plan: delete lone pending, anonymise shared records, drop my confirmations',
        () {
      final reports = [
        report('PENDING'),
        report('ACCEPTED', status: ComplaintStatus.inProgress),
        report('CONFIRMED')..witnessUids = ['someone'],
        report('MERGED')..confirmationCount = 2,
        report('LOCAL_ONLY', uploaded: false),
        report('THEIRS', reporter: 'other')..witnessUids = ['me'],
        report('UNRELATED', reporter: 'other'),
      ];
      final p = planAccountDeletion(reports, 'me');
      expect(p.delete.map((r) => r.id), ['PENDING']);
      expect(p.anonymize.map((r) => r.id), ['ACCEPTED', 'CONFIRMED', 'MERGED']);
      expect(p.unwitness.map((r) => r.id), ['THEIRS']);
    });

    test('checks the password first, then server, account, phone', () async {
      final store = HazardStore([
        report('PENDING'),
        report('ACCEPTED', status: ComplaintStatus.inProgress),
        report('THEIRS', reporter: 'other')..witnessUids = ['me'],
      ]);
      final backend = FakePrivacy();
      await deleteAccountAndData(
          backend: backend,
          store: store,
          uid: 'me',
          password: 'secret1',
          wipePhoneFiles: false);
      expect(backend.calls, [
        'reauth',
        'delete PENDING',
        'anonymize ACCEPTED',
        'unwitness THEIRS',
        'stats',
        'auth',
      ]);
      expect(store.all, isEmpty, reason: 'nothing left on the phone');
    });

    test('wrong password: nothing is deleted', () async {
      final store = HazardStore([report('PENDING')]);
      final backend = FakePrivacy()..wrongPassword = true;
      await expectLater(
          deleteAccountAndData(
              backend: backend,
              store: store,
              uid: 'me',
              password: 'nope00',
              wipePhoneFiles: false),
          throwsException);
      expect(backend.calls, ['reauth']);
      expect(store.all, hasLength(1));
    });
  });

  group('sync', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('privacy'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('only the blurred photo is uploaded; the original is then deleted',
        () async {
      final blurred = File('${tmp.path}/blurred.jpg')..writeAsBytesSync([1]);
      final original = File('${tmp.path}/original.jpg')..writeAsBytesSync([2]);
      final r = report('NEW', reporter: 'bob', uploaded: false)
        ..photoPath = blurred.path
        ..photoOriginalPath = original.path;
      final store = HazardStore([r]);
      final backend = FakeBackend();
      expect(await SyncService(store, backend).syncNow(), isTrue);
      expect(backend.photos, ['NEW']); // শুধু ঝাপসা ছবি
      expect(original.existsSync(), isFalse);
      expect(r.photoOriginalPath, isNull);
      expect(blurred.existsSync(), isTrue);
    });

    test('officer re-blur uploads a new version and deletes the old one',
        () async {
      final newPhoto = File('${tmp.path}/v1.jpg')..writeAsBytesSync([3]);
      final r = report('R')..photoUrl = 'fsphoto:R';
      final store = HazardStore([r]);
      store.replacePhoto(r, newPhoto.path, areas: 1);
      expect([r.photoUrl, r.previousPhotoUrl, r.photoVersion, r.areasBlurred],
          [null, 'fsphoto:R', 1, 1]);
      final backend = FakeBackend();
      expect(await SyncService(store, backend).syncNow(), isTrue);
      expect(backend.photos, ['R_v1']);
      expect(backend.deletedPhotos, ['fsphoto:R']);
      expect([r.photoUrl, r.previousPhotoUrl], ['fsphoto:R_v1', null]);
    });

    test('privacy fields survive a save/load', () {
      final r = report('R')
        ..photoOriginalPath = '/x/orig.jpg'
        ..facesBlurred = 2
        ..areasBlurred = 1
        ..aiTrainingConsent = true;
      final again = HazardReport.fromJson(r.toJson());
      expect([
        again.photoOriginalPath,
        again.facesBlurred,
        again.areasBlurred,
        again.aiTrainingConsent
      ], [
        '/x/orig.jpg',
        2,
        1,
        true
      ]);
    });
  });

  testWidgets('Privacy screen: sections and AI consent off by default',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = AppSettings();
    await settings.load();
    expect(settings.aiTrainingConsent, isFalse);
    await tester.pumpWidget(testApp(const PrivacyScreen()));
    await tester.pumpAndSettle();
    for (final title in [
      'What we collect',
      'Why',
      'Who can see it',
      'How long it is kept',
      'Use my report photos to improve the AI',
      'Delete my account and data',
    ]) {
      expect(find.text(title), findsWidgets, reason: title);
    }
    expect(appSettings.aiTrainingConsent, isFalse);
    await tester.tap(find.text('Use my report photos to improve the AI'));
    await tester.pumpAndSettle();
    expect(appSettings.aiTrainingConsent, isTrue);
    await appSettings.setAiTrainingConsent(false);
  });
}
