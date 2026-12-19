import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_application_1/config/network_config.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../anti_fake_test.dart' show FakeBackend;
import '../analytics/fixtures.dart';

class Backend extends FakeBackend {
  String? uid = 'a';
  int pulls = 0;
  bool fail = false, reject = false;
  Completer<void>? gate;
  List<HazardReport> rows = [];
  @override
  String? get currentUid => uid;
  @override
  Future<void> createReport(HazardReport r) async {
    if (reject) throw StateError('permission-denied');
    await super.createReport(r);
  }

  @override
  Future<({List<HazardReport> reports, int? newestMicros})> pullSince(
      int? since) async {
    pulls++;
    if (gate != null) await gate!.future;
    if (fail) throw TimeoutException('unreachable');
    return (reports: rows, newestMicros: null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const wifi = [ConnectivityResult.wifi], off = [ConnectivityResult.none];
  late DateTime time;
  late Backend back;
  late HazardStore store;
  late SyncService service;
  late StreamController<List<ConnectivityResult>> changes;
  late List<ConnectivityResult> link;
  SyncService make() => SyncService(store, back,
      clock: () => time,
      readLink: () async => link,
      linkChanges: changes.stream);
  Future<void> flush() async {
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppNetwork.enabled = true;
    time = now;
    changes = StreamController.broadcast(sync: true);
    link = off;
    back = Backend();
    store = HazardStore([]);
    service = make();
    await service.start();
  });
  tearDown(() async {
    service.dispose();
    await changes.close();
    AppNetwork.enabled = false;
  });
  test('app network gate invalidates stale pull when disabled mid-flight',
      () async {
    back.rows = [report(1)];
    final gate = back.gate = Completer<void>();
    changes.add(wifi);
    await flush();
    expect(service.isSyncing, isTrue);
    AppNetwork.enabled = false;
    gate.complete();
    await flush();
    expect(store.all, isEmpty);
    expect(service.lastSyncAt, isNull);
    expect(service.isSyncing, isFalse);
    AppNetwork.enabled = true;
    await flush();
    expect(store.all, hasLength(1));
  });
  test('identity stream is observed once and released on disposal', () async {
    final sessions = StreamController<String?>.broadcast(sync: true);
    final s = SyncService(store, back,
        clock: () => time,
        readLink: () async => off,
        linkChanges: changes.stream,
        sessionChanges: sessions.stream);
    await s.start();
    await s.start();
    expect(sessions.hasListener, isTrue);
    back.uid = null;
    sessions.add(null);
    await flush();
    expect(s.lastSyncAt, isNull);
    s.dispose();
    expect(sessions.hasListener, isFalse);
    await sessions.close();
  });
  test('never synced, link loss, restored and duplicate events', () async {
    expect(service.lastSyncAt, isNull);
    expect(await service.syncNow(), isFalse);
    changes.add(wifi);
    await flush();
    expect(service.lastSyncAt, time);
    expect(service.restored, isTrue);
    changes.add(wifi);
    await service.start();
    await flush();
    expect(back.pulls, 1);
    changes.add(off);
    expect(service.isOnline, isFalse);
    expect(service.lastSyncAt, time);
  });
  test('resume rechecks transport and disposal releases exactly one listener',
      () async {
    link = wifi;
    service.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await flush();
    expect(back.pulls, 1);
    expect(changes.hasListener, isTrue);
    service.dispose();
    expect(changes.hasListener, isFalse);
    service = make();
    await service.start();
    await flush();
    expect(back.pulls, 2);
  });
  test('app disable blocks automatic, manual and pending refresh', () async {
    AppNetwork.enabled = false;
    changes.add(wifi);
    expect(await service.syncNow(), isFalse);
    expect(back.pulls, 0);
    AppNetwork.enabled = true;
    await flush();
    expect(back.pulls, 1);
    AppNetwork.enabled = false;
    expect(service.isOnline, isFalse);
  });
  test('unreachable service on Wi-Fi retains prior success', () async {
    changes.add(wifi);
    await flush();
    time = time.add(const Duration(hours: 2));
    back.fail = true;
    expect(await service.syncNow(), isFalse);
    expect(service.isOnline, isTrue);
    expect(service.unreachable, isTrue);
    expect(service.lastSyncAt, now);
  });
  test('partial push failure cannot advance timestamp after successful pull',
      () async {
    store.addOrMerge(report(1, local: true), allowMerge: false);
    back.reject = true;
    changes.add(wifi);
    await flush();
    expect(back.pulls, 1);
    expect(service.failedCount, 1);
    expect(service.lastSyncAt, isNull);
    back.reject = false;
    expect(await service.syncNow(), isTrue);
    expect(service.lastSyncAt, time);
  });
  test('previous account private draft is neither pushed nor counted',
      () async {
    store.addOrMerge(report(1, local: true, uid: 'b'), allowMerge: false);
    changes.add(wifi);
    await flush();
    expect(back.created, isEmpty);
    expect(service.pendingCount, 0);
  });
  test(
      'restart restores success only for matching user, ignores old device key',
      () async {
    changes.add(wifi);
    await flush();
    service.dispose();
    service = make();
    await service.start();
    expect(service.lastSyncAt!.isAtSameMomentAs(time), isTrue);
    back.uid = 'b';
    await service.accountChanged();
    expect(service.lastSyncAt, isNull);
    back.uid = 'a';
    await service.accountChanged();
    expect(service.lastSyncAt!.isAtSameMomentAs(time), isTrue);
    time = time.subtract(const Duration(minutes: 1));
    expect(service.lastSyncAt, isNull);
  });
  for (final invalid in ['broken', '2026-14-37', '2099-01-01T00:00:00.000Z']) {
    test('reject timestamp $invalid', () async {
      SharedPreferences.setMockInitialValues({
        'sync_last_success:a': invalid,
        'sync_last_success': now.toIso8601String()
      });
      service.dispose();
      service = make();
      await service.start();
      expect(service.lastSyncAt, isNull);
    });
  }
  test('stale pull cannot publish after logout, manual calls coalesce',
      () async {
    final gate = back.gate = Completer<void>();
    back.rows = [report(1)];
    changes.add(wifi);
    await flush();
    expect(service.isSyncing, isTrue);
    expect(await service.syncNow(), isFalse);
    back.uid = null;
    await service.accountChanged();
    gate.complete();
    await flush();
    expect(service.lastSyncAt, isNull);
    expect(store.all, isEmpty);
    expect(service.isSyncing, isFalse);
  });
}
