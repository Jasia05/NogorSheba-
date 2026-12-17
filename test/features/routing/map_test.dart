import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/config/app_theme.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/screens/hazard_map_screen.dart';
import 'package:flutter_application_1/screens/main_navigation_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/features/routing/widgets/route_cards.dart';
import '../../test_app.dart';
import 'fixtures.dart';

void main() {
  late FakeProvider api;
  late Session auth;
  late FakeSecurity backend;
  late Planner model;
  bool screenOwns = false;
  setUp(() {
    appSettings.language = LanguageMode.english;
    api = FakeProvider();
    screenOwns = false;
    auth = Session();
    backend = FakeSecurity();
    model = Planner(
        auth: auth,
        identity: backend,
        store: HazardStore([report('on-road')]),
        provider: api,
        clock: () => now);
    model.edit(Stop.start);
    model.locate((name: 'City Park', point: origin));
    model.locate((name: 'Museum', point: end));
  });
  tearDown(() async {
    if (!screenOwns) model.dispose();
    await backend.events.close();
  });
  final en = localizationsFor(const Locale('en'));
  Future<void> pump(WidgetTester t,
      {String lang = 'en', ThemeMode mode = ThemeMode.dark}) async {
    screenOwns = true;
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    appSettings.language =
        lang == 'en' ? LanguageMode.english : LanguageMode.bangla;
    await t.pumpWidget(testApp(HazardMapScreen(planner: model),
        locale: Locale(lang), themeMode: mode));
    await t.pumpAndSettle();
  }

  Future<void> tap(WidgetTester t, String label) async {
    final f = find.text(label).first;
    await t.pumpAndSettle();
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets(
      'existing bottom navigation opens planner and preserves GIS entry',
      (t) async {
    await t.pumpWidget(testApp(const MainNavigationScreen(cameras: [])));
    await t.pumpAndSettle();
    await t.tap(find.text(en.navMap));
    await t.pumpAndSettle();
    expect(find.byType(HazardMapScreen), findsOneWidget);
    expect(find.byTooltip(en.gisTitle), findsOneWidget);
    expect(find.text(en.srSession), findsOneWidget);
  });
  for (final lang in ['en', 'bn']) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets(
          '$lang $theme narrow screen, accessible controls and alternatives',
          (t) async {
        final l = localizationsFor(Locale(lang));
        await pump(t, lang: lang, mode: theme);
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(api.calls, 0);
        expect(find.text(l.srAttribution), findsOneWidget);
        expect(t.getSemantics(find.byTooltip(l.srSearch)).tooltip, l.srSearch);
        await tap(t, l.srFind);
        expect(find.byType(PolylineLayer), findsOneWidget);
        expect(
            t
                .widget<PolylineLayer>(find.byType(PolylineLayer))
                .polylines
                .length,
            2);
        expect(model.selected!.route, bypass);
        expect(find.text(l.srLow), findsOneWidget);
        await tap(t, l.srCompare);
        expect(find.byType(RouteCards), findsOneWidget);
        expect(find.textContaining(l.srFast), findsWidgets);
        expect(find.textContaining(l.srBalance), findsOneWidget);
        expect(find.textContaining(l.srExtraTime), findsNWidgets(2));
        expect(find.textContaining(l.srDelta), findsOneWidget);
        await tap(t, l.srUse);
        expect(model.selected!.route, direct);
        expect(find.text(l.srHigh), findsOneWidget);
        expect(find.textContaining(l.srWarnings), findsOneWidget);
        await tap(t, l.srOthers);
        expect(
            t
                .widget<PolylineLayer>(find.byType(PolylineLayer))
                .polylines
                .length,
            1);
        await tap(t, l.srCompare);
        expect(find.textContaining(l.reportDetailsTitle), findsOneWidget);
        expect(find.textContaining(l.srCount), findsNWidgets(2));
        expect(t.takeException(), isNull);
        await t.tap(find.byTooltip(l.srBack));
        await t.pumpAndSettle();
        expect(find.byType(FlutterMap), findsOneWidget);
        expect(pal.brightness,
            theme == ThemeMode.dark ? Brightness.dark : Brightness.light);
      });
    }
  }
  testWidgets(
      'explicit search only, long mixed text, keyboard and endpoint selection',
      (t) async {
    await pump(t);
    await t.tap(find.text(en.srStart));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(en.srSearch));
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 275);
    addTearDown(t.view.resetViewInsets);
    const query = 'ঢাকা University বড় একটি পরিচিত স্থাপনা ঢাকা শহর';
    await t.enterText(find.byType(TextField), query);
    await t.pump(const Duration(seconds: 2));
    expect(api.searches, 0);
    await t.testTextInput.receiveAction(TextInputAction.search);
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    expect(api.searches, 1);
    await t.ensureVisible(find.byType(ListTile));
    await t.pumpAndSettle();
    await t.tap(find.byType(ListTile));
    await t.pumpAndSettle();
    expect(model.start.name, query);
    expect(api.calls, 0);
    expect(t.takeException(), isNull);
  });
  testWidgets('map picking works with public search disabled', (t) async {
    api.searchAvailable = false;
    await pump(t);
    await t.tap(find.byTooltip(en.srSearch));
    await t.pumpAndSettle();
    expect(find.text(en.srDisabled), findsOneWidget);
    await t.tap(find.byTooltip(en.srBack));
    await t.pumpAndSettle();
    final map = find.byType(FlutterMap);
    await t.tapAt(t.getCenter(map) + const Offset(60, -50));
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle();
    expect(model.destination.name, isEmpty);
    expect(api.calls, 0);
    expect(api.searches, 0);
  });
  testWidgets('one route with insufficient inventory and no alternative claim',
      (t) async {
    model.store.updateStatus(model.store.all.first,
        status: ComplaintStatus.repaired, now: now);
    api.answer = () async => [direct];
    await pump(t);
    await tap(t, en.srFind);
    expect(find.text(en.srOnly), findsOneWidget);
    expect(find.text(en.srNone), findsOneWidget);
    await tap(t, en.srDetails);
    expect(find.text(en.srNoHits), findsOneWidget);
    expect(find.text(en.srUse), findsNothing);
  });
  testWidgets('offline, failed request, empty response and controlled retry',
      (t) async {
    api.enabled = false;
    await pump(t);
    expect(find.text(en.srOffline), findsOneWidget);
    await tap(t, en.srFind);
    expect(api.calls, 0);
    api.enabled = true;
    api.answer = () async => throw Problem.timeout;
    await tap(t, en.gisRetry);
    expect(find.text(en.srTimeout), findsOneWidget);
    api.answer = () async => [];
    await tap(t, en.gisRetry);
    expect(find.text(en.srNoRoute), findsOneWidget);
    expect(find.byType(PolylineLayer), findsNothing);
  });
  testWidgets('loading and logout clear map, search and pending route',
      (t) async {
    final promise = Completer<List<Candidate>>();
    api.answer = () => promise.future;
    await pump(t);
    await t.tap(find.text(en.srFind));
    await t.pump();
    expect(find.text(en.srLoading), findsOneWidget);
    auth.use(null);
    promise.complete([direct]);
    await t.pumpAndSettle();
    expect(find.text(en.srSession), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('search empty, field reset and provider error', (t) async {
    api.lookup = (_) async => [];
    await pump(t);
    await t.tap(find.byTooltip(en.srSearch));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Park');
    await tap(t, en.srSubmit);
    expect(find.text(en.srEmpty), findsOneWidget);
    api.lookup = (_) async => throw Problem.throttled;
    await t.enterText(find.byType(TextField), 'Lake');
    await tap(t, en.srSubmit);
    expect(find.text(en.srBusy), findsOneWidget);
  });
}
