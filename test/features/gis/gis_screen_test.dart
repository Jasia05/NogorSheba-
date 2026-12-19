import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_application_1/features/gis/screens/hazard_intelligence_screen.dart';
import 'package:flutter_application_1/features/gis/widgets/gis_details.dart';
import 'package:flutter_application_1/features/gis/widgets/hazard_filter_sheet.dart';
import 'package:flutter_application_1/features/gis/widgets/hazard_heatmap_layer.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/screens/hazard_map_screen.dart';
import 'package:flutter_application_1/screens/municipal/municipal_dashboard_screen.dart';
import 'package:flutter_application_1/screens/report_details_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../rbac_test.dart' show FakeAuthBackend;
import '../../test_app.dart';
import 'fixtures.dart';

Future<TestSession> show(WidgetTester tester, List<HazardReport> rows,
    {bool bn = false, bool municipal = false}) async {
  final auth = TestSession(municipal ? officer : citizen);
  appSettings.language = bn ? LanguageMode.bangla : LanguageMode.english;
  await tester.binding.setSurfaceSize(const Size(360, 700));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(testApp(
      HazardIntelligenceScreen(
          session: auth.currentUser,
          store: HazardStore(rows),
          auth: auth,
          authority: auth.currentUser?.authority),
      locale: appSettings.locale,
      themeMode: bn ? ThemeMode.light : ThemeMode.dark));
  await tester.pumpAndSettle();
  return auth;
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting());
  testWidgets('empty offline map and guide', (tester) async {
    await show(tester, []);
    expect(find.text(tr.gisEmpty), findsOneWidget);
    expect(find.text(tr.gisOffline), findsOneWidget);
    await tap(tester, find.byTooltip(tr.gisLegend));
    expect(find.text(tr.gisScale), findsOneWidget);
  });
  testWidgets('ranked zone, details, focus and account invalidation',
      (tester) async {
    final auth = await show(tester, sample());
    expect(find.text(tr.gisCount('5')), findsOneWidget);
    await tap(tester, find.byTooltip(tr.gisTop));
    await tap(tester, find.textContaining(tr.gisZone('1')));
    expect(find.byType(GisDetails), findsOneWidget);
    expect(find.text(tr.gisPeakAlert), findsOneWidget);
    expect(find.textContaining('private-'), findsNothing);
    await tap(tester, find.text(tr.gisFocus));
    await tap(tester, find.byTooltip(tr.gisList));
    auth.change(null);
    await tester.pumpAndSettle();
    expect(find.byType(HazardDirectory), findsNothing);
    expect(find.text(tr.gisAccess), findsOneWidget);
    expect(find.text(tr.gisCount('5')), findsNothing);
  });
  testWidgets('Bangla officer list and unclustered information',
      (tester) async {
    await show(tester, sample(), bn: true, municipal: true);
    expect(find.text('ঝুঁকি বিশ্লেষণ'), findsOneWidget);
    expect(find.text(tr.gisCount(num0(4))), findsOneWidget);
    await tap(tester, find.byTooltip(tr.gisList));
    await tap(tester, find.text(HazardType.unknown.label));
    expect(find.text(tr.gisUnknown), findsOneWidget);
    expect(find.text(tr.gisUnrated), findsOneWidget);
  });
  testWidgets('isolated severe point remains selectable', (tester) async {
    await show(tester, [report('single')]);
    expect(find.text(tr.gisSingleCount('1')), findsOneWidget);
    await tap(tester, find.byIcon(Icons.location_on_rounded));
    expect(find.textContaining(tr.gisCritical), findsOneWidget);
  });
  testWidgets('modes retain pan and zoom, heat layer accepts gestures',
      (tester) async {
    await show(tester, sample());
    MapCamera camera() => tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;
    await tap(tester, find.byTooltip(tr.gisPlus));
    final zoom = camera().zoom;
    final center = camera().center;
    await tap(tester, find.text(tr.gisHeat));
    expect(find.byType(HazardHeatmapLayer), findsOneWidget);
    expect(camera().zoom, zoom);
    expect(camera().center, center);
    await tester.drag(find.byType(FlutterMap), const Offset(45, 20));
    await tester.pumpAndSettle();
    final moved = camera().center;
    expect(moved, isNot(center));
    await tap(tester, find.text(tr.gisPoints));
    expect(camera().center, moved);
    expect(find.byType(HazardHeatmapLayer), findsNothing);
    await tap(tester, find.byTooltip(tr.gisFit));
    expect(camera().center, isNot(moved));
  });
  testWidgets('filters, show singles, settings, opacity and reset',
      (tester) async {
    await show(tester, sample());
    await tap(tester, find.byTooltip(tr.gisFilters));
    final sheet = find.byType(HazardFilterSheet);
    Finder inside(String text) =>
        find.descendant(of: sheet, matching: find.text(text));
    await tap(tester, inside(HazardType.severePothole.label));
    expect(inside(tr.gisFiltered), findsOneWidget);
    await tap(tester, inside(tr.gisReset));
    await tap(tester, inside(tr.gisSingles));
    expect(find.text(tr.gisCount('3')), findsWidgets);
    await tap(tester, inside(tr.gisReset));
    for (final key in ['epsilon', 'minPts', 'opacity']) {
      final slider = find.byKey(ValueKey(key));
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      await tester.drag(slider, const Offset(80, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text(tr.gisZoneCount('0')), findsWidgets);
    await tap(tester, inside(tr.gisDefaults));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tap(tester, inside(tr.gisDone));
    expect(find.text(tr.gisZoneCount('1')), findsOneWidget);
    await tap(tester, find.text(tr.gisHeat));
    expect(
        tester
            .widget<HazardHeatmapLayer>(find.byType(HazardHeatmapLayer))
            .opacity,
        isNot(0.7));
  });
  testWidgets('both original map entry points and guarded report details',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    authController.attachBackend(FakeAuthBackend());
    appSettings.language = LanguageMode.english;
    Future<void> complete(Future<void> op) async {
      await tester.pump(const Duration(seconds: 1));
      await op;
      await tester.pumpAndSettle();
    }

    await complete(
        authController.signupCitizen('Test', 'citizen@example.com', '123456'));
    hazardStore.addOrMerge(report('local-test'), allowMerge: false);
    await tester.pumpWidget(testApp(const HazardMapScreen()));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip(tr.gisTitle));
    expect(find.byType(HazardIntelligenceScreen), findsOneWidget);
    await tap(tester, find.byTooltip(tr.gisList));
    await tap(tester, find.text(HazardType.openManhole.label));
    await tap(tester, find.text(tr.reportDetailsTitle));
    expect(find.byType(ReportDetailsScreen), findsOneWidget);
    await complete(authController.logout());
    expect(find.byType(ReportDetailsScreen), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await complete(authController.loginOfficer(
        'officer@dncc.gov.bd', 'officer123', officer.authority!));
    await tester.pumpWidget(testApp(
        MunicipalDashboardScreen(officer: authController.currentUser!)));
    await tester.pumpAndSettle();
    await tap(tester, find.text(tr.tabHeatmap));
    await tap(tester, find.byTooltip(tr.gisTitle));
    expect(find.text(tr.gisCount('1')), findsOneWidget);
    await complete(authController.logout());
  });

  testWidgets(
      'rendered density peak follows a projected report after pan and rotation',
      (tester) async {
    await show(tester, [report('single')]);
    await tap(tester, find.text(tr.gisHeat));
    final boundary = tester.renderObject<RenderRepaintBoundary>(find
        .descendant(
            of: find.byType(HazardHeatmapLayer),
            matching: find.byType(RepaintBoundary))
        .first);
    final map =
        tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    final center = map.camera.center;
    Future<void> check() async {
      final point = map.camera.latLngToScreenPoint(center);
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes =
            (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        int alpha(int x, int y) =>
            bytes.getUint8(4 * (y * image.width + x) + 3);
        expect(alpha(point.x.round(), point.y.round()), greaterThan(60));
        expect(alpha(0, 0), 0);
        image.dispose();
      });
    }

    await check();
    await tester.drag(find.byType(FlutterMap), const Offset(40, 20));
    map.rotate(35);
    await tester.pumpAndSettle();
    await check();
  });

  testWidgets('narrow phone and enlarged Bangla text keep controls usable',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(tester, sample(), bn: true);
    await tester.binding.setSurfaceSize(const Size(320, 580));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip(tr.gisFilters));
    await tap(tester, find.text(tr.gisDone));
    await tap(tester, find.byTooltip(tr.gisList));
    await tap(
        tester,
        find.descendant(
            of: find.byType(HazardDirectory),
            matching: find.textContaining(tr.gisZone(num0(1)))));
    expect(find.byType(GisDetails), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
