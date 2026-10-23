import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/screens/language_choice_screen.dart';
import 'package:flutter_application_1/screens/main_navigation_screen.dart';
import 'package:flutter_application_1/screens/municipal/municipal_dashboard_screen.dart';
import 'package:flutter_application_1/screens/onboarding_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'package:flutter_application_1/state/user_profile.dart';

import 'rbac_test.dart' show FakeAuthBackend;

/// সার্ভারের `users/{uid}`-এর নকল — ফোন বদলালেও থাকে।
class FakeProfiles implements ProfileBackend {
  final store = <String, UserProfile>{};
  @override
  Future<UserProfile?> fetch(String uid) async => store[uid];
  @override
  Future<void> save(String uid, UserProfile p) async => store[uid] = p;
}

late FakeAuthBackend auth;
late FakeProfiles server;

/// "নতুন ফোন": এই ফোনের সব সংরক্ষিত তথ্য মুছে, ভাষা ফোনের মতো।
void newPhone() {
  SharedPreferences.setMockInitialValues({});
  appSettings
    ..language = LanguageMode.english
    ..banglaDigits = true;
}

Future<void> settle(WidgetTester tester, [Future<void>? f]) async {
  if (f != null) await tester.runAsync(() => f);
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

/// চার পাতার নির্দেশনা পার হয়ে সম্মতি দিয়ে শেষ করা।
Future<void> finishOnboarding(WidgetTester tester,
    {required String next,
    required String consent,
    required String start}) async {
  for (var i = 0; i < 3; i++) {
    await tester.tap(find.text(next));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(consent));
  await tester.pump();
  await tester.tap(find.text(start));
  await settle(tester);
}

void main() {
  setUpAll(initializeDateFormatting);
  setUp(() {
    newPhone();
    auth = FakeAuthBackend();
    server = FakeProfiles();
    authController.attachBackend(auth);
    profileController
      ..resetForTest()
      ..backend = server;
  });
  tearDown(() async {
    await authController.logout();
    appSettings.language = LanguageMode.system;
  });

  Future<void> signUp(WidgetTester tester, String email) async {
    await tester.pumpWidget(const RoadHazardApp());
    await tester.pump();
    await settle(tester, authController.signupCitizen('New', email, 'secret1'));
  }

  testWidgets('new user → Bangla → instructions in Bangla → Home in Bangla',
      (tester) async {
    await signUp(tester, 'new@example.com');
    expect(find.byType(LanguageChoiceScreen), findsOneWidget);
    expect(find.textContaining('Choose your language'), findsOneWidget);

    await tester.tap(find.text('বাংলা'));
    await settle(tester);
    expect(appSettings.language, LanguageMode.bangla);
    expect(appSettings.banglaDigits, isTrue);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('রাস্তার বিপদ জানান'), findsOneWidget);
    expect(find.text('ভাষা বদলান / Change language'), findsOneWidget);

    await finishOnboarding(tester,
        next: 'পরের ধাপ', consent: 'আমি বুঝেছি ও রাজি', start: 'শুরু করুন');
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(find.text('হোম'), findsOneWidget); // বাংলায় নিচের ট্যাব

    final saved = server.store['u-new@example.com']!;
    expect(saved.language, LanguageMode.bangla);
    expect(saved.onboardingCompleted, isTrue);
    expect(saved.consentAt, isNotNull);
  });

  testWidgets('new user → English → instructions in English → Home',
      (tester) async {
    appSettings.language = LanguageMode.bangla; // ফোন বাংলায় থাকলেও
    await signUp(tester, 'en@example.com');
    await tester.tap(find.text('English'));
    await settle(tester);
    expect(find.text('Report road hazards'), findsOneWidget);
    await finishOnboarding(tester,
        next: 'Next', consent: 'I understand and agree', start: 'Get started');
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(server.store['u-en@example.com']!.language, LanguageMode.english);
  });

  testWidgets('login-screen toggle is preselected, but the page still shows',
      (tester) async {
    await tester.pumpWidget(const RoadHazardApp());
    await tester.pump();
    await tester.tap(find.text('বাং'));
    await tester.pumpAndSettle();
    await settle(
        tester, authController.signupCitizen('X', 'x@e.com', 'secret1'));
    expect(find.byType(LanguageChoiceScreen), findsOneWidget);
    expect(profileController.suggestedLanguage, LanguageMode.bangla);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('"Change language" on the first instructions page goes back',
      (tester) async {
    await signUp(tester, 'oops@example.com');
    await tester.tap(find.text('বাংলা'));
    await settle(tester);
    await tester.tap(find.text('ভাষা বদলান / Change language'));
    await settle(tester);
    expect(find.byType(LanguageChoiceScreen), findsOneWidget);
    await tester.tap(find.text('English'));
    await settle(tester);
    expect(find.text('Report road hazards'), findsOneWidget);
  });

  testWidgets('returning user on another phone skips both pages',
      (tester) async {
    await signUp(tester, 'back@example.com');
    await tester.tap(find.text('বাংলা'));
    await settle(tester);
    await finishOnboarding(tester,
        next: 'পরের ধাপ', consent: 'আমি বুঝেছি ও রাজি', start: 'শুরু করুন');
    await settle(tester, authController.logout());

    newPhone(); // অন্য ফোন / আবার ইনস্টল: ভাষা ইংরেজি, কোনো কপি নেই
    profileController.resetForTest();
    profileController.backend = server;
    await tester.pumpWidget(const RoadHazardApp());
    await settle(
        tester, authController.loginCitizen('back@example.com', 'secret1'));
    expect(find.byType(LanguageChoiceScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(appSettings.language, LanguageMode.bangla, reason: 'from profile');
    expect(find.text('হোম'), findsOneWidget);
  });

  testWidgets('a second new user on the same phone gets both pages',
      (tester) async {
    await signUp(tester, 'first@example.com');
    await tester.tap(find.text('English'));
    await settle(tester);
    await finishOnboarding(tester,
        next: 'Next', consent: 'I understand and agree', start: 'Get started');
    await settle(tester, authController.logout());

    await settle(tester,
        authController.signupCitizen('Two', 'second@example.com', 'secret1'));
    expect(find.byType(LanguageChoiceScreen), findsOneWidget);
    // প্রথম জন আবার লগইন করলে সরাসরি হোম
    await settle(tester, authController.logout());
    await settle(
        tester, authController.loginCitizen('first@example.com', 'secret1'));
    expect(find.byType(MainNavigationScreen), findsOneWidget);
  });

  testWidgets('existing account (before this version) goes straight Home',
      (tester) async {
    appSettings.language = LanguageMode.bangla;
    await tester.pumpWidget(const RoadHazardApp());
    await settle(
        tester,
        authController.loginOfficer(
            'officer@dncc.gov.bd', 'officer123', MunicipalityAuthority.dncc));
    expect(find.byType(MunicipalDashboardScreen), findsOneWidget);
    expect(find.byType(LanguageChoiceScreen), findsNothing);
    final p = server.store['u-dncc']!;
    expect([p.language, p.onboardingCompleted], [LanguageMode.bangla, true],
        reason: 'language taken from the current app setting');
  });

  testWidgets('new officer: language page, then officer instructions',
      (tester) async {
    auth.addNewOfficer(
        'new@dscc.gov.bd', 'u-new-off', MunicipalityAuthority.dscc);
    await tester.pumpWidget(const RoadHazardApp());
    await settle(
        tester,
        authController.loginOfficer(
            'new@dscc.gov.bd', 'officer123', MunicipalityAuthority.dscc));
    expect(find.byType(LanguageChoiceScreen), findsOneWidget);
    await tester.tap(find.text('English'));
    await settle(tester);
    expect(find.text("Your city's complaints"), findsOneWidget);
    for (final title in [
      'Review and accept',
      'Repair with proof',
      'Not a real hazard?'
    ]) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
    }
    await tester.tap(find.text('I understand'));
    await tester.pump();
    await tester.tap(find.text('Get started'));
    await settle(tester);
    expect(find.byType(MunicipalDashboardScreen), findsOneWidget);
  });

  testWidgets('changing language later updates the saved profile',
      (tester) async {
    await signUp(tester, 'later@example.com');
    await tester.tap(find.text('English'));
    await settle(tester);
    await finishOnboarding(tester,
        next: 'Next', consent: 'I understand and agree', start: 'Get started');
    await settle(tester, appSettings.setLanguage(LanguageMode.bangla));
    expect(server.store['u-later@example.com']!.language, LanguageMode.bangla);
    final local = (await SharedPreferences.getInstance())
        .getString('user_profile_u-later@example.com');
    expect(local, contains('"bangla"'));
  });
}
