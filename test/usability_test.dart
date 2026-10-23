import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

HazardReport report(String id,
        {String reporter = 'me',
        ComplaintStatus status = ComplaintStatus.pending,
        double lat = 23.79}) =>
    HazardReport(
      id: id,
      type: HazardType.openManhole,
      severity: 5,
      confidence: 0.8,
      latitude: lat,
      longitude: 90.41,
      timestamp: DateTime(2026, 10, 1),
      reporterId: reporter,
      status: status,
      address: 'Road 11, Banani',
    );

void main() {
  setUpAll(initializeDateFormatting);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appSettings
      ..language = LanguageMode.english
      ..systemLocaleOverride = null;
  });
  tearDown(() {
    appSettings
      ..language = LanguageMode.system
      ..onboardingDone = true;
  });

  group('notifications', () {
    test('my report accepted / repaired / sent back', () {
      final store = HazardStore([report('A'), report('B'), report('C')]);
      final got = <RemoteChange>[];
      store.onRemoteChanges = got.addAll;
      store.applyRemote([
        report('A', status: ComplaintStatus.inProgress)..uploaded = true,
        report('B', status: ComplaintStatus.repaired)..uploaded = true,
        report('C')..uploaded = true, // কিছু বদলায়নি
      ]);
      expect(got.map((c) => c.report.id), ['A', 'B']);
      final n = noticesFor(got, uid: 'me', mine: true, nearby: false);
      expect(n.map((x) => x.title), [
        'Your report was accepted',
        'Marked repaired — is it really fixed?',
      ]);
      expect(n.first.body, contains('Road 11, Banani'));
      expect(noticesFor(got, uid: 'me', mine: false, nearby: false), isEmpty);
    });

    test('no notification for my own change (I reopened it)', () {
      final r = report('A', status: ComplaintStatus.inProgress)
        ..history = [
          StatusEvent(StatusEvent.reopened, DateTime(2026), by: 'me')
        ];
      final n = noticesFor([RemoteChange(r, ComplaintStatus.repaired, 0)],
          uid: 'me', mine: true, nearby: false);
      expect(n, isEmpty);
    });

    test('nearby: only when enabled, within 500 m, repaired or confirmed', () {
      final near =
          report('N', reporter: 'other', status: ComplaintStatus.repaired);
      final far = report('F',
          reporter: 'other', status: ComplaintStatus.repaired, lat: 23.80);
      final seen = report('S', reporter: 'other')..witnessUids = ['x', 'y'];
      final changes = [
        RemoteChange(near, ComplaintStatus.inProgress, 0),
        RemoteChange(far, ComplaintStatus.inProgress, 0),
        RemoteChange(seen, ComplaintStatus.pending, 1),
      ];
      expect(
          noticesFor(changes,
              uid: 'me', mine: true, nearby: false, myLat: 23.79, myLng: 90.41),
          isEmpty,
          reason: 'off by default');
      final n = noticesFor(changes,
          uid: 'me', mine: true, nearby: true, myLat: 23.79, myLng: 90.41);
      expect(n.map((x) => x.reportId), ['N', 'S']);
      expect(n.last.body, contains('2 people'));
    });

    test('settings defaults: my reports on, nearby off', () async {
      final s = AppSettings();
      await s.load();
      expect(s.notifyMyReports, isTrue);
      expect(s.notifyNearby, isFalse);
      expect(s.onboardingDone, isFalse);
    });
  });

  group('language', () {
    test('defaults to the phone language', () {
      final s = AppSettings()..systemLocaleOverride = const Locale('bn', 'BD');
      expect(s.locale.languageCode, 'bn');
      s.systemLocaleOverride = const Locale('fr');
      expect(s.locale.languageCode, 'en');
      s.language = LanguageMode.bangla;
      expect(s.locale.languageCode, 'bn');
    });

    test('Bangla text and Bangla digits', () {
      appSettings.language = LanguageMode.bangla;
      expect(HazardType.openManhole.label, 'খোলা ম্যানহোল');
      expect(ComplaintStatus.pending.citizenLabel, 'পর্যালোচনার অপেক্ষায়');
      expect(num0(2026), '২০২৬');
      expect(tr.bannerOffline(3, num0(3)),
          'অফলাইন — ৩টি রিপোর্ট পাঠানোর অপেক্ষায়');
      expect(dateFmt('d MMM').format(DateTime(2026, 10, 20)), contains('২০'));
      appSettings.language = LanguageMode.english;
      expect(
          tr.bannerOffline(1, num0(1)), 'Offline — 1 report waiting to send');
      expect(tr.bannerOffline(0, '0'),
          'Offline — everything is saved on this phone');
    });

    testWidgets('switching language rebuilds the app in Bangla',
        (tester) async {
      await tester.pumpWidget(const RoadHazardApp());
      await tester.pump();
      expect(find.text('Citizen Login'), findsOneWidget);
      await appSettings.setLanguage(LanguageMode.bangla);
      await tester.pumpAndSettle();
      expect(find.text('নাগরিক লগইন'), findsOneWidget);
      expect(find.text('Citizen Login'), findsNothing);
    });
  });
}
