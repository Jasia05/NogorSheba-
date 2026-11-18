import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/config/platform_features.dart';
import 'package:flutter_application_1/screens/auth/auth_screen.dart';
import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/screens/main_navigation_screen.dart';
import 'package:flutter_application_1/services/backend_connection.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'package:flutter_application_1/widgets/phone_only_notice.dart';

import 'test_app.dart';

/// ডেস্কটপ (macOS) হিসেবে চালানো; শেষে অবশ্যই ফেরত।
Future<void> asDesktop(Future<void> Function() body) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

void main() {
  setUpAll(initializeDateFormatting);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appSettings.language = LanguageMode.english;
    backendConnection.resetForTest();
  });
  tearDown(() {
    appSettings.language = LanguageMode.system;
    backendConnection.resetForTest();
  });

  group('why the server is unavailable', () {
    Future<bool> online() async => true;
    Future<bool> offline() async => false;

    test('missing platform setup is a configuration problem', () async {
      for (final e in [
        UnsupportedError('DefaultFirebaseOptions have not been configured for '
            'macos - you can reconfigure this by running the FlutterFire CLI'),
        MissingPluginException('No implementation found'),
        Exception('[firebase_auth/keychain-error] An error occurred'),
      ]) {
        expect(await BackendConnection.classify(e, online),
            BackendProblem.notConfigured,
            reason: '$e');
      }
    });

    test('other failures: no internet vs server', () async {
      final e = Exception('[cloud_firestore/unavailable] The service is down');
      expect(await BackendConnection.classify(e, offline),
          BackendProblem.noInternet);
      expect(
          await BackendConnection.classify(e, online), BackendProblem.server);
      // ইন্টারনেট দেখতে গিয়েও ব্যর্থ = ইন্টারনেট নেই
      expect(
          await BackendConnection.classify(
              e, () async => throw Exception('dns')),
          BackendProblem.noInternet);
    });

    test('try again after a failure, without restarting', () async {
      var attempts = 0;
      final c = BackendConnection(hasInternet: () async => false)
        ..connector = () async {
          if (++attempts == 1) throw Exception('socket closed');
        };
      expect(await c.connect(), isFalse);
      expect(c.problem, BackendProblem.noInternet);
      expect(c.message, contains('No internet connection'));
      expect(c.detail, contains('socket closed'));
      expect(await c.connect(), isTrue);
      expect([c.connected, c.problem, attempts], [true, null, 2]);
      // যুক্ত থাকলে আর চেষ্টা করে না
      expect(await c.connect(), isTrue);
      expect(attempts, 2);
    });
  });

  group('login screen', () {
    testWidgets('shows the reason and a working "Try again"', (tester) async {
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var fail = true;
      backendConnection.connector = () async {
        if (fail) {
          throw UnsupportedError('DefaultFirebaseOptions have not been '
              'configured for macos');
        }
      };
      await tester.runAsync(backendConnection.connect);
      await tester.pumpWidget(testApp(const AuthScreen()));
      await tester.pump();

      expect(find.textContaining("isn't set up to connect"), findsOneWidget);
      expect(find.textContaining('restart'), findsNothing);
      // কারিগরি বিবরণ চাইলে
      await tester.tap(find.text('Technical details'));
      await tester.pump();
      expect(
          find.textContaining('not been configured for macos'), findsOneWidget);

      // সাইন-আপের ভুলও একই কারণ বলে
      await expectLater(
          authController.signupCitizen('A', 'a@b.com', 'secret1'),
          throwsA(isA<AuthException>().having((e) => e.message, 'message',
              contains("isn't set up to connect"))));

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(backendConnection.connected, isTrue);
      expect(find.text('Try again'), findsNothing);
    });

    testWidgets('no banner while connected or never tried', (tester) async {
      await tester.pumpWidget(testApp(const AuthScreen()));
      expect(find.text('Try again'), findsNothing);
    });
  });

  group('desktop (macOS)', () {
    test('phone-only features are off on desktop, on for phones', () async {
      expect(PlatformFeatures.isPhone, isTrue); // টেস্ট = Android
      await asDesktop(() async {
        expect(PlatformFeatures.isPhone, isFalse);
        expect([
          PlatformFeatures.camera,
          PlatformFeatures.dashcam,
          PlatformFeatures.rideMode,
          PlatformFeatures.onDeviceAi
        ], everyElement(isFalse));
      });
    });

    testWidgets('dashcam and report tabs explain why; map and lists work',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await asDesktop(() async {
        await tester
            .pumpWidget(testApp(const MainNavigationScreen(cameras: [])));
        await tester.pump();

        await tester.tap(find.text('Dashcam'));
        await tester.pump();
        expect(find.byType(PhoneOnlyNotice), findsOneWidget);
        expect(find.text('Available in the phone app'), findsOneWidget);
        expect(find.textContaining('dashcam uses your phone'), findsOneWidget);

        await tester.tap(find.text('Report'));
        await tester.pump();
        expect(find.textContaining('A report needs a photo'), findsOneWidget);
        expect(find.textContaining('see the map, follow your complaints'),
            findsOneWidget);

        await tester.tap(find.text('My Reports'));
        await tester.pump();
        expect(find.byType(PhoneOnlyNotice), findsNothing);
        await tester.pumpWidget(const SizedBox());
      });
    });

    testWidgets('Ride mode toggle is disabled with a reason', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await asDesktop(() async {
        await tester.pumpWidget(
            testApp(HomeScreen(onStartDashcam: () {}, onReportHazard: () {})));
        await tester.pump();
        final toggle =
            tester.widget<SwitchListTile>(find.byType(SwitchListTile));
        expect(toggle.onChanged, isNull);
        expect(find.text('Ride mode works on your phone while you travel.'),
            findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    });
  });
}
