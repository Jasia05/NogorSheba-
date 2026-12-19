import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_application_1/features/profile/screens/personal_profile_screen.dart';
import 'package:flutter_application_1/features/profile/screens/password_forms.dart';
import 'package:flutter_application_1/features/profile/widgets/security_widgets.dart';
import 'package:flutter_application_1/features/profile/services/account_security.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/screens/auth/auth_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import '../../test_app.dart';
import 'fixtures.dart';

Future<void> press(WidgetTester tester, String text) async {
  final target = text == tr.prChange &&
          find.byType(ChangePasswordForm).evaluate().isNotEmpty
      ? find.widgetWithText(FilledButton, text)
      : find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  late FakeSecurity backend;
  late AccountSecurity security;
  late MemoryProfiles store;
  late Session auth;
  late HazardStore reports;
  setUpAll(() async {
    await initializeDateFormatting();
  });
  setUp(() {
    auth = Session();
    backend = FakeSecurity();
    security = AccountSecurity(backend);
    accountSecurity = security;
    reports = HazardStore();
    store = MemoryProfiles();
    appSettings.language = LanguageMode.english;
  });
  tearDown(() async {
    accountSecurity = null;
    await backend.events.close();
    auth.dispose();
    reports.dispose();
    appSettings.language = LanguageMode.system;
  });
  Future<void> show(WidgetTester t,
      {bool bangla = false,
      ThemeMode theme = ThemeMode.light,
      double scale = 1}) async {
    appSettings.language = bangla ? LanguageMode.bangla : LanguageMode.english;
    t.view.physicalSize = const Size(340, 620);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MediaQuery(
        data: MediaQueryData(
            size: const Size(340, 620), textScaler: TextScaler.linear(scale)),
        child: testApp(
            PersonalProfileScreen(
                auth: auth, security: security, store: store, reports: reports),
            locale: Locale(bangla ? 'bn' : 'en'),
            themeMode: theme)));
    await t.pumpAndSettle();
  }

  for (final bn in [false, true]) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('profile, edit and keyboard on narrow screen $theme bn=$bn',
          (t) async {
        await show(t, bangla: bn, theme: theme, scale: 1.6);
        expect(find.text(tr.prTitle), findsOneWidget);
        expect(find.text(tr.prScope), findsOneWidget);
        await press(t, tr.prEdit);
        t.view.viewInsets = const FakeViewPadding(bottom: 240);
        await t.pumpAndSettle();
        await t.ensureVisible(find.text(tr.prSave));
        expect(t.takeException(), isNull);
      });
    }
  }
  testWidgets('profile accessibility, actions and descriptive labels',
      (t) async {
    final semantics = t.ensureSemantics();
    try {
      await show(t);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      await expectLater(t, meetsGuideline(textContrastGuideline));
    } finally {
      semantics.dispose();
    }
  });
  testWidgets(
      'citizen fields sourced from authenticated identity and read only',
      (t) async {
    await show(t);
    expect(find.text('Initial'), findsOneWidget);
    expect(find.text('a@example.test'), findsOneWidget);
    expect(find.text(tr.authTabCitizen), findsOneWidget);
    expect(
        find.text(
            dateFmt('d MMMM y').format(backend.current!.joined!.toLocal())),
        findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text(tr.prNone), findsOneWidget);
  });
  testWidgets('officer sees official municipality but cannot edit it',
      (t) async {
    auth.use('a', officer: true);
    await show(t);
    expect(find.text(MunicipalityAuthority.dncc.fullName), findsOneWidget);
    expect(find.text(tr.authTabOfficer), findsOneWidget);
    await press(t, tr.prEdit);
    expect(find.byType(TextFormField), findsNWidgets(3));
    expect(find.text(tr.fieldAuthority), findsNothing);
  });
  testWidgets('mismatched identity cannot see personal profile', (t) async {
    backend.switchTo('b');
    await show(t);
    expect(find.text(tr.prUnavailable), findsOneWidget);
    expect(find.text(tr.prEdit), findsNothing);
    expect(store.reads, 0);
  });
  testWidgets('session loss while editor is open clears all fields', (t) async {
    await show(t);
    await press(t, tr.prEdit);
    await t.enterText(find.byType(TextFormField).first, 'Local Draft');
    auth.use(null);
    await t.pumpAndSettle();
    expect(find.text('Local Draft'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(tr.prUnavailable), findsOneWidget);
  });
  testWidgets('editing validates phone before saving only local fields',
      (t) async {
    await show(t);
    await press(t, tr.prEdit);
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'New Name');
    await t.enterText(fields.at(1), '123');
    await press(t, tr.prSave);
    expect(find.text(tr.prPhoneError), findsOneWidget);
    expect(store.entries, isEmpty);
    await t.enterText(fields.at(1), '12345678');
    await t.enterText(fields.at(2), 'Sample road');
    await press(t, tr.prSave);
    expect(store.entries['a']!.profile.address, 'Sample road');
    expect(find.text('New Name'), findsOneWidget);
    expect(backend.calls, isEmpty);
  });
  testWidgets('load error allows retry', (t) async {
    store.fail = true;
    await show(t);
    expect(find.text(tr.prLoadError), findsOneWidget);
    store.fail = false;
    await press(t, tr.retry);
    expect(find.text(tr.prEdit), findsOneWidget);
  });
  testWidgets(
      'verification optional, cooldown visible, refresh disables resend',
      (t) async {
    await show(t);
    expect(find.text(tr.prOptional), findsOneWidget);
    expect(backend.calls, isEmpty);
    await press(t, tr.prVerify);
    expect(find.text(tr.prSeconds(num0(60))), findsOneWidget);
    await press(t, tr.prRefresh);
    expect(find.text(tr.prVerified), findsOneWidget);
    expect(find.text(tr.prVerify), findsNothing);
  });
  testWidgets(
      'password mismatch stays local, matching submission reauthenticates',
      (t) async {
    await show(t);
    await press(t, tr.prChange);
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'x' * 8);
    await t.enterText(fields.at(1), 'aB42#' * 4);
    expect(find.byType(StrengthMeter), findsOneWidget);
    await press(t, tr.prChange);
    expect(find.text(tr.prMismatch), findsOneWidget);
    expect(backend.calls, isEmpty);
    await t.enterText(fields.at(2), 'aB42#' * 4);
    await press(t, tr.prChange);
    expect(backend.calls, ['reauth a', 'update a']);
    expect(find.byType(TextFormField), findsNothing);
  });
  testWidgets('security errors clear fields and allow retry', (t) async {
    backend.error = AccountIssue.credentials;
    await show(t);
    await press(t, tr.prChange);
    for (var i = 0; i < 3; i++) {
      await t.enterText(find.byType(TextFormField).at(i), 'z' * 7);
    }
    await press(t, tr.prChange);
    expect(find.text(tr.prWrong), findsOneWidget);
    for (final w in t.widgetList<TextField>(find.byType(TextField))) {
      expect(w.controller!.text, isEmpty);
      expect(w.obscureText, isTrue);
    }
  });
  testWidgets(
      'login link validates email and returns after generic reset result',
      (t) async {
    await t.pumpWidget(testApp(const AuthScreen()));
    await t.pumpAndSettle();
    await press(t, tr.prForgot);
    await press(t, tr.prReset);
    expect(find.text(tr.vEnterEmail), findsOneWidget);
    expect(backend.calls, isEmpty);
    await t.enterText(find.byType(TextFormField), 'person@example.test');
    await press(t, tr.prReset);
    expect(find.text(tr.prResetDone), findsOneWidget);
    expect(backend.calls, ['reset person@example.test']);
    await press(t, tr.prReturn);
    expect(find.byType(AuthScreen), findsOneWidget);
  });
  testWidgets('officer login exposes standard recovery without role changes',
      (t) async {
    await t.pumpWidget(testApp(const AuthScreen()));
    await t.pumpAndSettle();
    await press(t, tr.authTabOfficer);
    await press(t, tr.prForgot);
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(backend.calls, isEmpty);
  });
  testWidgets('signup alone displays strength guidance on auth screen',
      (t) async {
    await t.pumpWidget(testApp(const AuthScreen()));
    await t.pumpAndSettle();
    expect(find.byType(StrengthMeter), findsNothing);
    await press(t, tr.authNewUser);
    expect(find.byType(StrengthMeter), findsOneWidget);
    expect(find.text(tr.prAdvice), findsOneWidget);
  });
  testWidgets('offline recovery displays localized retry feedback', (t) async {
    backend.error = AccountIssue.offline;
    await t.pumpWidget(
        testApp(ForgotPasswordScreen('person@example.test', security)));
    await t.pumpAndSettle();
    await press(t, tr.prReset);
    expect(find.text(tr.prOffline), findsOneWidget);
    expect(find.text(tr.prResetDone), findsNothing);
  });
}
