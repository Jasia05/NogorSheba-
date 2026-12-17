import 'dart:async';
import 'package:flutter_application_1/features/offline/services/notice_policy.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'package:flutter_application_1/state/app_navigation.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../analytics/fixtures.dart';

const active = ComplaintStatus.inProgress,
    done = ComplaintStatus.repaired,
    pending = ComplaintStatus.pending;
Position fix(
    {double meters = 0, double accuracy = 10, DateTime? at, double? lat}) {
  final point =
      const Distance().offset(const LatLng(23.881234, 90.121234), meters, 0);
  return Position(
      longitude: point.longitude,
      latitude: lat ?? point.latitude,
      timestamp: at ?? now,
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Synchronized status', () {
    late AppUser? user;
    late NotificationService service;
    late HazardStore store;
    late List<AppNotice> sent;
    late List<String?> tokens;
    late int cancels;
    late bool allowed;
    Completer<bool>? gate;
    NotificationService build() => NotificationService.testing(() => user,
            store, () async => gate == null ? allowed : await gate!.future,
            (n, t) async {
          sent.add(n);
          tokens.add(t);
        }, () async {
          cancels++;
        });
    Future<void> change(HazardReport r,
        {ComplaintStatus before = pending}) async {
      store.applyRemote([r]);
      await service.handle([RemoteChange(r, before, 0)], uid: user?.id);
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      appSettings.language = LanguageMode.english;
      appSettings.notifyMyReports = true;
      appSettings.notifyNearby = false;
      user = citizen;
      sent = [];
      tokens = [];
      cancels = 0;
      allowed = true;
      gate = null;
      store = HazardStore([]);
      service = build();
      await service.sessionChanged();
    });
    tearDown(() {
      appNavigation.pendingReportId = null;
      appSettings.notifyMyReports = true;
    });
    test('quiet first pull even if local records already exist', () async {
      for (int i = 0; i < 10; i++) {
        await change(report(i, status: active));
      }
      expect(sent, isEmpty);
      await service.pulled('a');
      await change(report(1, status: active));
      expect(sent, isEmpty);
    });
    test(
        'acceptance, repair, reopening and a second repair use distinct events',
        () async {
      await service.pulled('a');
      for (final (i, status, old, kind) in [
        (1, active, pending, StatusEvent.accepted),
        (2, done, active, StatusEvent.repaired),
        (3, active, done, StatusEvent.reopened),
        (4, done, active, StatusEvent.repaired)
      ]) {
        await change(
            report(1, status: status, events: [
              StatusEvent(kind, jan.add(Duration(days: i)), by: 'officer')
            ]),
            before: old);
      }
      expect(sent.map((n) => n.title), [
        tr.notifAcceptedTitle,
        tr.notifRepairedTitle,
        tr.offReopen,
        tr.notifRepairedTitle
      ]);
      expect(sent.every((n) => n.body == tr.offNotice), isTrue);
      expect(tokens.toSet(), hasLength(4));
      expect(tokens.first, hasLength(32));
    });
    test('unchanged status and self action are quiet', () async {
      await service.pulled('a');
      await change(report(0));
      await change(
          report(2,
              status: active,
              events: [StatusEvent(StatusEvent.reopened, jan, by: 'a')]),
          before: done);
      expect(sent, isEmpty);
    });
    test(
        'remote merge callback delivers once, first insert is not a transition',
        () async {
      await service.pulled('a');
      Future<void>? handling;
      store.onRemoteChanges =
          (events) => handling = service.handle(events, uid: 'a');
      store.applyRemote([report(10)]);
      expect(handling, isNull);
      store.applyRemote([report(10, status: active)]);
      await handling;
      expect(sent, hasLength(1));
    });
    test('replayed and out-of-order events cannot supersede newer repairs',
        () async {
      await service.pulled('a');
      await change(report(1, status: done, resolved: now), before: active);
      await change(report(1, status: active, accepted: jan));
      await change(report(1, status: done, resolved: now), before: active);
      expect(sent, hasLength(1));
    });
    test('undated transition stays deduplicated on restart', () async {
      await service.pulled('a');
      await change(report(4, status: active));
      service = build();
      await service.sessionChanged();
      await change(report(4, status: active));
      await change(report(5, status: active));
      expect(sent, hasLength(2));
    });
    test('permission denial and disabled preference never post', () async {
      await service.pulled('a');
      allowed = false;
      await change(report(0, status: active));
      allowed = true;
      appSettings.notifyMyReports = false;
      await change(report(1, status: active));
      appSettings.notifyMyReports = true;
      await change(report(0, status: active));
      expect(sent, isEmpty);
    });
    test('demo, dirty and unrelated reports excluded', () async {
      await service.pulled('a');
      await change(report(0, id: 'DEMO-90', status: active));
      await change(report(1, status: active, local: true));
      await change(report(2, status: active, uid: 'b'));
      expect(sent, isEmpty);
    });
    test('tap rechecks owner, current report and opaque payload after logout',
        () async {
      await service.pulled('a');
      await change(report(1, status: active));
      await service.tapped('R-1');
      expect(appNavigation.pendingReportId, isNull);
      await service.tapped(tokens.single!);
      expect(appNavigation.takeReportRequest(), 'R-1');
      expect(service.canOpen('R-1'), isTrue);
      expect(service.canOpen('missing'), isFalse);
      user = null;
      await service.sessionChanged();
      expect(cancels, greaterThanOrEqualTo(1));
      expect(service.canOpen('R-1'), isFalse);
      user = citizen;
      await service.sessionChanged();
      await service.tapped(tokens.single!);
      expect(appNavigation.pendingReportId, isNull);
    });
    test('different account cannot consume old payload or old baseline',
        () async {
      await service.pulled('a');
      await change(report(1, status: active));
      user = const AppUser(id: 'b', displayName: 'B', role: UserRole.citizen);
      await service.sessionChanged();
      await service.tapped(tokens.single!);
      expect(appNavigation.pendingReportId, isNull);
      await change(report(2, status: active, uid: 'b'));
      expect(sent, hasLength(1));
      await service.pulled('b');
      await change(report(3, status: active, uid: 'b'));
      expect(sent, hasLength(2));
    });
    test('in-flight authorization cannot post after a session change',
        () async {
      await service.pulled('a');
      gate = Completer<bool>();
      final delivery = change(report(1, status: active));
      await Future<void>.delayed(Duration.zero);
      user = null;
      final exit = service.sessionChanged();
      gate!.complete(true);
      await delivery;
      await exit;
      expect(sent, isEmpty);
    });
  });

  test(
      'offline foreground delivery uses supplied authorization, safe text, and Ride Mode exclusion',
      () async {
    SharedPreferences.setMockInitialValues({});
    appSettings.notifyNearby = true;
    appSettings.language = LanguageMode.bangla;
    addTearDown(() {
      appSettings.notifyNearby = false;
      appSettings.language = LanguageMode.english;
    });
    final hazard = report(10, status: active, severity: 5);
    final store = HazardStore([hazard]);
    final sent = <AppNotice>[];
    var allowed = false, foreground = true;
    Position? location = fix();
    final service = NotificationService.testing(
        () => citizen, store, () async => allowed, (n, token) async {
      sent.add(n);
      expect(token, isNull);
    }, () async {},
        clock: () => now,
        location: () async => location,
        active: () => foreground);
    await service.sessionChanged();
    await service.nearby(fix());
    allowed = true;
    foreground = false;
    await service.nearby(fix());
    foreground = true;
    location = null;
    await service.nearby(fix());
    location = fix();
    service.riding = true;
    await service.nearby(fix());
    service.riding = false;
    expect(sent, isEmpty);
    await service.nearby(fix());
    await service.nearby(fix());
    expect(sent.single.title, contains(tr.offNearby));
    expect(sent.single.title, contains(hazard.type.label));
    expect(sent.single.body, tr.offCaution);
    expect(sent.single.body, isNot(contains('Secret')));
  });

  test('a Ride Mode warning also suppresses immediate alerts after exiting',
      () {
    final p = ProximityPolicy()..suppress('R-2', now);
    expect(
        p.evaluate(
            [report(2, status: active, severity: 5)], citizen, fix(), now,
            foreground: true, ride: false, enabled: true, permitted: true),
        isNull);
  });

  group('Proximity', () {
    late ProximityPolicy policy;
    late HazardReport hazard;
    HazardReport? run(Position? position,
            {DateTime? at,
            bool enabled = true,
            bool permitted = true,
            bool ride = false,
            bool activeApp = true}) =>
        policy.evaluate([hazard], citizen, position, at ?? now,
            foreground: activeApp,
            ride: ride,
            enabled: enabled,
            permitted: permitted);
    setUp(() {
      policy = ProximityPolicy();
      hazard = report(2, status: active, severity: 4);
    });
    test('nearest eligible hazard at inclusive 100 m boundary', () {
      expect(run(fix(meters: 100)), same(hazard));
    });
    test('outside radius and low severity do not alert', () {
      expect(run(fix(meters: 105)), isNull);
      hazard.severity = 3;
      expect(run(fix()), isNull);
      hazard.severity = 5;
      expect(run(fix()), same(hazard));
    });
    test('open manhole uses existing high risk rule even at severity 2', () {
      hazard = report(1, type: HazardType.openManhole, status: active);
      expect(run(fix()), same(hazard));
    });
    test('invalid, unavailable, stale, future or inaccurate fix suppressed',
        () {
      for (final p in [
        null,
        fix(lat: double.nan),
        fix(lat: 91),
        fix(accuracy: 0),
        fix(accuracy: 31),
        fix(at: jan),
        fix(at: now.add(const Duration(seconds: 1)))
      ]) {
        expect(run(p), isNull);
      }
      expect(
          run(fix(accuracy: 30, at: now.subtract(const Duration(seconds: 30)))),
          isNotNull);
    });
    test('pending, repaired, private, demo and unknown hazards are ineligible',
        () {
      for (final r in [
        report(1, severity: 5),
        report(2, status: done, severity: 4),
        report(3, status: active, local: true, severity: 5),
        report(4, status: active, id: 'DEMO-4', severity: 5),
        report(5, status: active, type: HazardType.unknown, severity: 5)
      ]) {
        hazard = r;
        expect(run(fix()), isNull);
      }
    });
    test('cooldown requires genuine exit and re-entry', () {
      expect(run(fix()), isNotNull);
      expect(run(fix()), isNull);
      expect(run(fix(meters: 155)), isNull);
      expect(run(fix()), isNull);
      final later = now.add(ProximityPolicy.cooldown);
      expect(run(fix(at: later), at: later), isNull);
      expect(run(fix(at: later, meters: 160), at: later), isNull);
      expect(run(fix(at: later), at: later), isNotNull);
    });
    test(
        'Ride Mode owns alerts, no permission, disabled and inactive are quiet',
        () {
      expect(run(fix(), ride: true), isNull);
      expect(run(fix(), permitted: false), isNull);
      expect(run(fix(), enabled: false), isNull);
      expect(run(fix(), activeApp: false), isNull);
      expect(run(fix()), isNotNull);
    });
    test('reset on account switch removes prior cooldown and enforces scope',
        () {
      expect(run(fix()), isNotNull);
      policy.reset();
      expect(
          policy.evaluate(
              [hazard], officer(MunicipalityAuthority.ccc), fix(), now,
              foreground: true, ride: false, enabled: true, permitted: true),
          isNull);
      expect(run(fix()), isNotNull);
    });
  });
}
