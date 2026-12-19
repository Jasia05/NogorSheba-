import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_application_1/features/analytics/controllers/analytics_controller.dart';
import 'package:flutter_application_1/features/analytics/services/report_export.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import '../profile/fixtures.dart' show Session, FakeSecurity;
import 'fixtures.dart';

void main() {
  setUpAll(initializeDateFormatting);
  final l = localizationsFor(const Locale('en'));
  late Session auth;
  late FakeSecurity identity;
  late HazardStore store;
  late Directory temp;
  late List<String> shares;
  setUp(() async {
    auth = Session();
    identity = FakeSecurity();
    store = HazardStore(sample());
    shares = [];
    temp = await Directory.systemTemp.createTemp('analytics-test');
  });
  tearDown(() async {
    await identity.events.close();
    await temp.delete(recursive: true);
  });
  Future<void> share(File file, String mime) async {
    expect(file.existsSync(), isTrue);
    expect(file.uri.pathSegments.last,
        matches(RegExp(r'^NogorSheba_\d+\.(csv|pdf)$')));
    if (mime == 'text/csv') {
      final text = await file.readAsString();
      expect(text, contains('R-1'));
      expect(text, isNot(contains('R-5')));
    }
    shares.add(mime);
  }

  AnalyticsController build({Render? pdf, ShareFile? send}) {
    final c = AnalyticsController(
        auth: auth,
        identity: identity,
        store: store,
        clock: () => now,
        exporter: ReportExport(
            directory: () async => temp,
            share: send ?? share,
            pdf: pdf ?? (_, __) async => Uint8List(3)));
    addTearDown(c.dispose);
    return c..refresh();
  }

  test('identity mismatch fails closed, including export', () async {
    identity.switchTo('b');
    final c = build();
    expect(c.active, isFalse);
    expect(c.data, isNull);
    expect(await c.export(Format.csv, l), isFalse);
    expect(shares, isEmpty);
  });
  test('logout discards results and filters permanently for this route', () {
    final c = build()..apply(const Selection(search: 'R-2'));
    expect(c.data!.rows.length, 1);
    auth.use(null);
    expect(c.data, isNull);
    auth.use('a');
    c.refresh();
    expect(c.active, isFalse);
  });
  test('same officer UID changing assignment invalidates earlier selection',
      () {
    identity.switchTo('officer');
    auth.user = officer(MunicipalityAuthority.dncc);
    final c = build();
    expect(c.data!.scope.assigned, MunicipalityAuthority.dncc);
    auth.user = officer(MunicipalityAuthority.rhd);
    c.refresh();
    expect(c.data, isNull);
    expect(c.active, isFalse);
  });
  test('Firebase session stream invalidates resources before app logout', () {
    final c = build();
    identity.switchTo(null);
    expect(c.data, isNull);
    expect(identity.events.hasListener, isFalse);
  });
  test(
      'sync notifications from shared hazard store reauthorize before recomputing',
      () {
    final c = build();
    store.loadDemoData([report(8, uid: 'b', local: true), report(9)]);
    expect(c.data!.rows.length, 5);
    expect(c.data!.performance.n, 4);
  });
  for (final format in Format.values) {
    test(
        '$format safe filename, content type, fresh filtered selection and cleanup',
        () async {
      final c = build();
      await Future<void>.delayed(Duration.zero);
      c.apply(const Selection(search: 'R-1'));
      expect(await c.export(format, l), isTrue);
      expect(shares, [format == Format.csv ? 'text/csv' : 'application/pdf']);
      expect(temp.listSync(), isEmpty);
      expect(c.busy, isFalse);
    });
  }
  for (final action in ['switch', 'filter', 'logout', 'replace', 'store']) {
    test('$action during a delayed render prevents stale share', () async {
      final gate = Completer<Uint8List>();
      final c = build(pdf: (_, __) => gate.future);
      await Future<void>.delayed(Duration.zero);
      final task = c.export(Format.pdf, l);
      expect(c.busy, isTrue);
      expect(await c.export(Format.csv, l), isFalse);
      switch (action) {
        case 'switch':
          identity.switchTo('b');
        case 'filter':
          c.apply(const Selection(search: 'R-2'));
        case 'logout':
          auth.use(null);
        case 'replace':
          auth.use('a');
        case 'store':
          store.loadDemoData([report(9)]);
      }
      gate.complete(Uint8List(1));
      await expectLater(task, throwsStateError);
      expect(shares, isEmpty);
      expect(temp.listSync(), isEmpty);
      expect(c.busy, isFalse);
    });
  }
  test('PDF rendering failure leaves controller usable', () async {
    final c = build(pdf: (_, __) async => throw StateError('render'));
    await Future<void>.delayed(Duration.zero);
    await expectLater(c.export(Format.pdf, l), throwsStateError);
    expect(c.busy, isFalse);
    expect(await c.export(Format.csv, l), isTrue);
  });
  test('failed platform share still deletes temporary files', () async {
    final c = build(send: (_, __) async => throw StateError('share'));
    await Future<void>.delayed(Duration.zero);
    await expectLater(c.export(Format.csv, l), throwsStateError);
    expect(temp.listSync(), isEmpty);
    expect(c.busy, isFalse);
  });
}
