import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/config/app_theme.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/screens/municipal/municipal_dashboard_screen.dart';
import 'package:flutter_application_1/features/analytics/screens/analytics_screen.dart';
import 'package:flutter_application_1/features/analytics/widgets/analytics_panel.dart';
import 'package:flutter_application_1/features/analytics/services/report_export.dart';
import 'package:flutter_application_1/features/analytics/controllers/analytics_controller.dart';
import '../profile/fixtures.dart' show Session, FakeSecurity;
import '../../test_app.dart';
import 'fixtures.dart';

void main() {
  setUpAll(initializeDateFormatting);
  final en = localizationsFor(const Locale('en'));
  late Session auth;
  late FakeSecurity backend;
  setUp(() {
    auth = Session();
    backend = FakeSecurity();
  });
  tearDown(() async {
    await backend.events.close();
  });
  AnalyticsController build(
          {List<HazardReport>? records,
          DateTime Function()? clock,
          ReportExport? exporter}) =>
      AnalyticsController(
          auth: auth,
          identity: backend,
          store: HazardStore(records ?? sample()),
          clock: clock ?? () => now,
          exporter: exporter ?? const ReportExport());
  Future<void> tap(WidgetTester tester, String label) async {
    final finder = find.text(label).first;
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  for (final municipal in [true, false]) {
    testWidgets(
        'navigation from ${municipal ? "municipal overview" : "home"} guards missing identity',
        (tester) async {
      appSettings.language = LanguageMode.english;
      await tester.pumpWidget(testApp(municipal
          ? MunicipalDashboardScreen(
              officer: officer(MunicipalityAuthority.dncc))
          : HomeScreen(onStartDashcam: () {}, onReportHazard: () {})));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text(en.anTitle), 220,
          scrollable: find.byType(Scrollable).first);
      await tap(tester, en.anTitle);
      expect(find.byType(AnalyticsScreen), findsOneWidget);
      expect(find.text(en.anNoSession), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AnalyticsScreen), findsNothing);
    });
  }
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    test('$mode text and chart contrast on the panel', () {
      final p = mode == ThemeMode.light ? AppPalette.light : AppPalette.dark;
      double ratio(Color a, Color b) {
        final x = a.computeLuminance() + .05, y = b.computeLuminance() + .05;
        return x > y ? x / y : y / x;
      }

      for (final c in [p.text, p.textMuted, p.primary, p.danger]) {
        expect(ratio(c, p.surface), greaterThanOrEqualTo(4.5));
      }
      for (final c in [
        p.primary,
        p.success,
        p.info,
        p.pending,
        p.danger,
        p.neutral
      ]) {
        expect(ratio(c, p.surfaceAlt), greaterThanOrEqualTo(3));
      }
    });
    for (final lang in ['en', 'bn']) {
      testWidgets(
          '$mode $lang narrow layout, labels, trends, metrics, filters and keyboard',
          (tester) async {
        tester.view.physicalSize = const Size(340, 680);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final l = localizationsFor(Locale(lang));
        final c = build();
        await tester.pumpWidget(testApp(AnalyticsScreen(controller: c),
            locale: Locale(lang), themeMode: mode));
        await tester.pumpAndSettle();
        expect(find.text(l.anOverview), findsOneWidget);
        expect(find.byType(ObservationCard), findsNWidgets(4));
        expect(
            find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is ProportionBar),
            findsNWidgets(14));
        final line = c.view(l).distributions.first.lines.first;
        expect(find.bySemanticsLabel('${line.label} ${line.value}'),
            findsOneWidget);
        await tap(tester, l.anHistory);
        await tap(tester, l.anWeek);
        expect(c.period, Period.week);
        await tap(tester, l.anPerf);
        expect(find.text(l.anMonthly), findsOneWidget);
        await tap(tester, l.anCompare);
        expect(find.text(l.anCompareNote), findsOneWidget);
        await tap(tester, l.anSearch);
        expect(find.byType(TextField), findsOneWidget);
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        addTearDown(tester.view.resetViewInsets);
        await tester.enterText(find.byType(TextField), 'R-২');
        await tester.pumpAndSettle();
        await tester.testTextInput.receiveAction(TextInputAction.search);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        expect(find.byType(ObservationCard), findsOneWidget);
        expect(c.data!.rows.single.ref, 'R-2');
        await tap(tester, l.gisReset);
        expect(find.byType(ObservationCard), findsNWidgets(4));
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets(
      'search, clear, date picker cancel, overdue filter, reset and empty match',
      (tester) async {
    final c = build();
    await tester.pumpWidget(testApp(AnalyticsScreen(controller: c)));
    await tester.pumpAndSettle();
    await tap(tester, en.anSearch);
    await tester.enterText(find.byType(TextField), 'trash');
    await tester.tap(find.byTooltip(en.anClear));
    await tester.pumpAndSettle();
    await tap(tester, en.anChoose);
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, en.anDueOnly);
    await tap(tester, en.anApply);
    expect(c.data!.rows.single.ref, 'R-1');
    await tap(tester, en.anSearch);
    await tester.enterText(find.byType(TextField), 'unknown-ref');
    await tap(tester, en.anApply);
    expect(find.text(en.anEmpty), findsOneWidget);
    await tap(tester, en.gisReset);
    expect(c.data!.filters.active, isFalse);
  });
  testWidgets('logout while editing destroys the search and matching reports',
      (tester) async {
    final c = build();
    await tester.pumpWidget(testApp(AnalyticsScreen(controller: c)));
    await tester.pumpAndSettle();
    await tap(tester, en.anSearch);
    await tester.enterText(find.byType(TextField), 'R-4');
    auth.use(null);
    await tester.pumpAndSettle();
    expect(find.text('R-4'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(en.anNoSession), findsOneWidget);
  });
  testWidgets('loading, localized error and retry to empty dashboard',
      (tester) async {
    bool fail = true;
    await tester.pumpWidget(testApp(Builder(
        builder: (_) => AnalyticsScreen(
            controller: build(
                records: [],
                clock: () {
                  if (fail) throw StateError('private');
                  return now;
                })))));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(en.anLoadError), findsOneWidget);
    fail = false;
    await tap(tester, en.retry);
    expect(find.text(en.anEmpty), findsOneWidget);
    expect(find.text('private'), findsNothing);
  });
  for (final format in Format.values) {
    testWidgets('$format sharing failures hide private error details',
        (tester) async {
      final c = build(
          exporter: ReportExport(
              directory: () async => throw StateError('private'),
              pdf: (_, __) async => throw StateError('private')));
      await tester.pumpWidget(testApp(AnalyticsScreen(controller: c)));
      await tester.pumpAndSettle();
      await tap(tester, format == Format.csv ? en.anCsv : en.anPdf);
      expect(find.text(en.anExportError), findsOneWidget);
      expect(find.textContaining('private'), findsNothing);
    });
  }
}
