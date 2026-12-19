import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/config/network_config.dart';
import 'package:flutter_application_1/features/analytics/controllers/analytics_controller.dart';
import 'package:flutter_application_1/features/analytics/screens/analytics_screen.dart';
import 'package:flutter_application_1/features/analytics/services/csv_report.dart';
import 'package:flutter_application_1/features/analytics/services/pdf_report.dart';
import 'package:flutter_application_1/features/gis/controllers/gis_controller.dart';
import 'package:flutter_application_1/features/gis/models/gis_analysis.dart';
import 'package:flutter_application_1/features/gis/services/density_grid.dart';
import 'package:flutter_application_1/features/offline/widgets/freshness.dart';
import 'package:flutter_application_1/features/offline/widgets/public_tiles.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/screens/settings_screen.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../test_app.dart';
import '../analytics/fixtures.dart';
import '../gis/fixtures.dart' as gis;
import '../profile/fixtures.dart' show Session, FakeSecurity;
import 'sync_test.dart' show Backend;

class ViewSync extends SyncService {
  ViewSync() : super(HazardStore([]), Backend(), clock: () => now);
  @override
  DateTime? get lastSyncAt => now.subtract(const Duration(days: 2));
  @override
  bool get isOnline => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppNetwork.enabled = false;
    appSettings.language = LanguageMode.english;
  });
  test(
      'only authorized shared active records reach clustering, density and details',
      () async {
    final auth = gis.TestSession(gis.citizen);
    final c = GisController(
        store: HazardStore([
          ...gis.sample(),
          gis.report('hidden')..uploaded = false,
          gis.report('dirty')..statusDirty = true
        ]),
        auth: auth,
        session: gis.citizen);
    addTearDown(c.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(c.result!.zones.single.members, hasLength(3));
    expect(c.result!.visible, hasLength(5));
    expect(c.canOpen('hidden'), isFalse);
    expect(c.canOpen('dirty'), isFalse);
    expect(c.canOpen('7'), isFalse);
    final grid = DensityGrid(60, 60);
    for (final _ in c.result!.visible) {
      grid.add(24, 24, 40);
    }
    expect(grid.values, contains(5));
    c.apply(const GisFilter(types: {HazardType.roadCrack}));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(c.result!.visible.single.item.type, HazardType.roadCrack);
    auth.change(gis.officer);
    expect(c.result, isNull);
  });
  test('empty cache has no manufactured observations', () async {
    final c = GisController(
        store: HazardStore([]),
        auth: gis.TestSession(gis.citizen),
        session: gis.citizen);
    addTearDown(c.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(c.result!.visible, isEmpty);
    expect(analyze([]).rows, isEmpty);
  });
  test('cached citizen observations and municipal records have distinct scope',
      () {
    final records = [
      report(1),
      report(2, local: true),
      report(3, uid: 'b', local: true),
      report(4, uid: 'b'),
      report(5, uid: 'b', authority: MunicipalityAuthority.ccc)
    ];
    final mine = analyze(records);
    expect(mine.rows, hasLength(2));
    expect(mine.local, 1);
    final municipal =
        analyze(records, user: officer(MunicipalityAuthority.dncc));
    expect(municipal.rows, hasLength(2));
    expect(municipal.local, 0);
    expect(() => Scope.select(citizen, 'b', records, now), throwsStateError);
    final filtered = analyze(records,
        selection: const Selection(search: 'crack', severity: 2));
    expect(filtered.rows, hasLength(2));
  });
  for (final lang in ['en', 'bn']) {
    test('offline CSV and $lang PDF do not expose private observations',
        () async {
      final l = localizationsFor(Locale(lang));
      final view = ReportView(
          analyze([report(1), report(2, uid: 'b', local: true)]), l,
          online: false);
      final csv = utf8.decode(csvReport(view));
      expect(csv, isNot(contains('Secret house')));
      expect(view.data.rows, hasLength(1));
      expect(
          view.contextLines.map((line) => line.label), contains(l.anOffline));
      expect(latin1.decode(await PdfReport.generate(view, valid: () => true)),
          startsWith('%PDF-'));
    });
    testWidgets(
        '$lang semantics on narrow phone with unavailable basemap and stale sync',
        (t) async {
      t.view.physicalSize = const Size(320, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      appSettings.language =
          lang == 'bn' ? LanguageMode.bangla : LanguageMode.english;
      final sync = ViewSync();
      addTearDown(sync.dispose);
      await t.pumpWidget(testApp(
          Scaffold(
              body: Column(children: [
            Freshness(sync),
            const Expanded(child: PublicTiles())
          ])),
          locale: Locale(lang),
          themeMode: lang == 'bn' ? ThemeMode.light : ThemeMode.dark));
      await t.pumpAndSettle();
      expect(find.text(tr.offMap), findsOneWidget);
      expect(find.byType(TileLayer), findsNothing);
      expect(find.textContaining(tr.offDisabled), findsOneWidget);
      expect(find.textContaining(tr.offOld), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(tr.offDays)), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('cache status visible and dashboard expires on account switch',
      (t) async {
    final auth = Session();
    final security = FakeSecurity();
    addTearDown(security.events.close);
    final controller = AnalyticsController(
        auth: auth,
        identity: security,
        store: HazardStore(sample()),
        clock: () => now);
    await t.pumpWidget(testApp(AnalyticsScreen(controller: controller)));
    await t.pumpAndSettle();
    expect(find.textContaining(tr.offNever), findsOneWidget);
    expect(find.textContaining(tr.anCached), findsOneWidget);
    auth.use('other');
    await t.pumpAndSettle();
    expect(controller.data, isNull);
    expect(find.byType(Freshness), findsNothing);
  });
  testWidgets(
      'connection, incomplete sync and unreachable messages are distinct',
      (t) async {
    final sync = ViewSync();
    addTearDown(sync.dispose);
    AppNetwork.enabled = true;
    await t.pumpWidget(testApp(Scaffold(body: Freshness(sync))));
    expect(find.textContaining(tr.offLink), findsOneWidget);
    sync.lastError = 'test failure';
    await t.pump(const Duration(minutes: 1));
    expect(find.textContaining(tr.offFailed), findsOneWidget);
    sync.unreachable = true;
    await t.pump(const Duration(minutes: 1));
    expect(find.textContaining(tr.offRemote), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    AppNetwork.enabled = false;
  });
  testWidgets(
      'notification preferences, permission and cache controls discoverable',
      (t) async {
    await t.pumpWidget(testApp(const SettingsScreen()));
    await t.scrollUntilVisible(find.text(tr.offAllow), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(tr.offHint), findsOneWidget);
    await t.scrollUntilVisible(find.text(tr.offClear), 100,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(tr.offClear), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
