import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/screens/about_ai_screen.dart';
import 'package:flutter_application_1/screens/auth/auth_screen.dart';
import 'package:flutter_application_1/screens/city_scorecard_screen.dart';
import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/screens/language_choice_screen.dart';
import 'package:flutter_application_1/screens/municipal/municipal_dashboard_screen.dart';
import 'package:flutter_application_1/screens/my_reports_screen.dart';
import 'package:flutter_application_1/screens/onboarding_screen.dart';
import 'package:flutter_application_1/screens/privacy_screen.dart';
import 'package:flutter_application_1/screens/report_details_screen.dart';
import 'package:flutter_application_1/screens/settings_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

import 'test_app.dart';

/// প্রধান স্ক্রিনগুলো দুই ভাষায়: বড় লেখায় (২×) কিছু কাটা পড়ে না/overflow হয় না,
/// চাপার জায়গা যথেষ্ট বড় ও লেবেলযুক্ত, লেখার কনট্রাস্ট যথেষ্ট।
final screens = <String, Widget Function()>{
  'Language choice': () => const LanguageChoiceScreen(),
  'Onboarding': () => const OnboardingScreen(),
  'Officer onboarding': () => const OnboardingScreen(officer: true),
  'Login': () => const AuthScreen(),
  'Home': () => HomeScreen(onStartDashcam: () {}, onReportHazard: () {}),
  'My Reports': () => const MyReportsScreen(),
  'Report details': () => const ReportDetailsScreen(reportId: 'A11Y-1'),
  'Settings': () => const SettingsScreen(),
  'Privacy': () => const PrivacyScreen(),
  'About the AI': () => const AboutAiScreen(),
  'City scorecard': () => const CityScorecardScreen(),
  'Officer dashboard': () => const MunicipalDashboardScreen(
      officer: AppUser(
          id: 'off1',
          displayName: 'Test Officer',
          role: UserRole.municipality,
          authority: MunicipalityAuthority.dncc)),
};

Future<void> pumpScreen(WidgetTester tester, Widget Function() screen,
    {required Locale locale,
    required ThemeMode theme,
    double textScale = 1}) async {
  appSettings
    ..language =
        locale.languageCode == 'bn' ? LanguageMode.bangla : LanguageMode.english
    ..themeMode = theme;
  await tester.pumpWidget(MediaQuery(
    data: MediaQueryData(
        size: const Size(390, 844), textScaler: TextScaler.linear(textScale)),
    child: testApp(screen(), locale: locale, themeMode: theme),
  ));

  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    hazardStore.loadDemoData([
      HazardReport(
        id: 'A11Y-1',
        type: HazardType.openManhole,
        severity: 5,
        confidence: 0.82,
        aiConfidence: 0.82,
        latitude: 23.79,
        longitude: 90.41,
        timestamp: DateTime(2026, 10, 1, 9),
        address: 'Road 11, Banani, Dhaka',
        status: ComplaintStatus.inProgress,
      ),
    ]);
  });
  tearDown(() => appSettings
    ..language = LanguageMode.system
    ..themeMode = ThemeMode.system);

  for (final theme in const [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in const [Locale('en'), Locale('bn')]) {
      group('${theme.name} · ${locale.languageCode}:', () {
        for (final MapEntry(key: name, value: build) in screens.entries) {
          testWidgets('$name fits at 2× text size', (tester) async {
            tester.view.physicalSize = const Size(390, 844);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            await pumpScreen(tester, build,
                locale: locale, theme: theme, textScale: 2);
            // overflow বা layout error হলে flutter_test নিজেই টেস্ট ব্যর্থ করে
            expect(tester.takeException(), isNull);
          });

          testWidgets('$name: tap targets, labels and contrast',
              (tester) async {
            tester.view.physicalSize = const Size(390, 844);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final handle = tester.ensureSemantics();
            await pumpScreen(tester, build, locale: locale, theme: theme);
            await expectLater(
                tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
            await expectLater(
                tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
            handle.dispose();
          });
        }
      });
    }
  }

  test('every English string has a Bangla translation', () {
    Map<String, dynamic> read(String f) =>
        jsonDecode(File('lib/l10n/$f').readAsStringSync())
            as Map<String, dynamic>;
    final en = read('app_en.arb'), bn = read('app_bn.arb');
    final keys = en.keys.where((k) => !k.startsWith('@'));
    expect(keys.length, greaterThan(400));
    for (final k in keys) {
      expect((bn[k] as String?)?.trim(), isNotEmpty, reason: k);
    }
  });
}
