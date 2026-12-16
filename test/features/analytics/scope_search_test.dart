import 'dart:convert';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_application_1/features/analytics/services/csv_report.dart';
import 'package:flutter_application_1/services/evaluation.dart' show toCsv;
import 'package:flutter_application_1/l10n/l10n.dart';
import 'fixtures.dart';

void main() {
  setUpAll(initializeDateFormatting);
  final en = localizationsFor(const Locale('en')),
      bn = localizationsFor(const Locale('bn'));
  test('UID, role and assignment are mandatory before any enumeration', () {
    for (final uid in [null, '', 'b', ' a']) {
      expect(() => Scope.select(citizen, uid, sample(), now), throwsStateError);
    }
    expect(Scope.valid(null, null), isFalse);
    expect(
        Scope.valid(
            const AppUser(
                id: 'a', displayName: '', role: UserRole.municipality),
            'a'),
        isFalse);
    expect(
        Scope.valid(
            const AppUser(
                id: 'a',
                displayName: '',
                role: UserRole.citizen,
                authority: MunicipalityAuthority.dncc),
            'a'),
        isFalse);
  });
  test(
      'shared cache rejects foreign, unowned, witness, mixed pending and demo records',
      () {
    final data = analyze([
      report(1, uid: 'b'),
      report(2, local: true, uid: 'b'),
      report(3, uid: null),
      report(4, uid: 'b')..confirmedBy = ['a'],
      report(5)..statusDirty = true,
      report(6)..verdictDirty = true,
      report(7)..pendingConfirmations = 1,
      report(8, local: true, reopens: 1),
      report(9, local: true)..confirmedBy = ['b'],
      report(10, source: ReportSource.dashcam),
      report(11, id: 'DEMO-11'),
      report(12, id: ' '),
      report(13,
          local: true,
          events: [StatusEvent(StatusEvent.submitted, jan, by: 'a')])
        ..syncStatus = SyncStatus.failed
    ]);
    expect(data.rows.single.ref, 'R-13');
    expect(data.rows.single.failed, isTrue);
    expect(data.performance.n, 0);
  });
  test('synced copy wins a duplicate and dashboard counts a submission once',
      () {
    for (final records in [
      [report(1, local: true), report(1)],
      [report(1), report(1, local: true), report(1)]
    ]) {
      final data = analyze(records);
      expect(data.rows.single.official, isTrue);
      expect(data.local, 0);
    }
  });
  for (final a in MunicipalityAuthority.values) {
    test(
        '${a.shortName} sees assigned clean submissions only, even when filters request others',
        () {
      final data = analyze([
        for (final v in MunicipalityAuthority.values)
          report(v.index, authority: v, uid: 'foreign'),
        report(9, local: true, authority: a),
        report(10, authority: a)..statusDirty = true,
        report(11, authority: a)..syncStatus = SyncStatus.failed,
        report(12, authority: a, id: 'DEMO-hidden'),
        report(13, authority: a, source: ReportSource.dashcam)
      ], user: officer(a));
      expect(data.rows.single.ref, 'R-${a.index}');
      expect(data.authorities, [a]);
      expect(data.forAuthority(a).count(ComplaintStatus.pending), 1);
      final other = MunicipalityAuthority.values.firstWhere((e) => e != a);
      expect(Selection(authority: other).apply(data.scope, now), isEmpty);
      final v = ReportView(data, en);
      expect(v.comparison.first.lines.single.label, en.anOnlyOne);
      expect(utf8.decode(csvReport(v)), isNot(contains(other.shortName)));
    });
  }
  test('only eligible authorities contribute to performance', () {
    final a = analyze(sample());
    expect(
        a.authorities, [MunicipalityAuthority.dncc, MunicipalityAuthority.rhd]);
    final north = a.forAuthority(MunicipalityAuthority.dncc);
    expect(north.n, 2);
    expect(north.reopenRate, 100);
    expect(north.repairRate, 0);
    final roads = a.forAuthority(MunicipalityAuthority.rhd);
    expect(roads.repairRate, 100);
    expect(roads.reopenRate, 0);
    expect(a.forAuthority(MunicipalityAuthority.ccc).repairRate, isNull);
  });
  test('multilingual terms, Bangla numerals, safe IDs, case and whitespace',
      () {
    final scope = analyze(sample()).scope;
    for (final q in [
      'R-২',
      '  mANHole   DNcc ',
      '${bn.typeOpenManhole} DNCC',
      en.sevCritical,
      bn.statusInProgressShort
    ]) {
      expect(Selection(search: q).apply(scope, now).single.ref, 'R-2',
          reason: q);
    }
    final id = HazardReport.generateId('CITIZEN');
    expect(
        analyze([report(1, id: id)],
                selection: Selection(search: id.toLowerCase()))
            .rows
            .single
            .ref,
        id);
  });
  test(
      'no free text, contact details, coordinates, UIDs or foreign IDs in search or exports',
      () {
    final scope = analyze([
      ...sample(),
      report(6, id: 'name@example.test'),
      report(7, id: '=HYPERLINK()')
    ]).scope;
    final dump = utf8.decode(
        csvReport(ReportView(Analysis(scope, const Selection(), now), en)));
    for (final q in [
      'R-5',
      'private-person',
      '@example',
      'Secret',
      '23.881234',
      '90.121234',
      'HYPERLINK',
      'Private ward',
      'other'
    ]) {
      expect(Selection(search: q).apply(scope, now), isEmpty);
      expect(dump, isNot(contains(q)));
    }
  });
  test(
      'inclusive civil range excludes both adjacent midnights and rejects reversed dates',
      () {
    final d = DateTime.utc(2026, 1, 1);
    final inputs = [
      for (int i = 0; i < 4; i++)
        report(i, submitted: d.add(Duration(hours: [-7, -6, 17, 18][i])))
    ];
    expect(
        analyze(inputs, selection: Selection(from: d, to: d))
            .rows
            .map((r) => r.ref),
        ['R-2', 'R-1']);
    expect(() => analyze(inputs, selection: Selection(from: jan, to: d)),
        throwsArgumentError);
  });
  test(
      'combined selection drives matching rows, charts, score, PDF view and CSV',
      () {
    final selection = Selection(
        from: jan,
        to: jan,
        search: 'r-1',
        type: HazardType.roadCrack,
        authority: MunicipalityAuthority.dncc,
        status: ComplaintStatus.pending,
        severity: 2,
        overdue: true);
    final a = analyze(sample(), selection: selection);
    expect(a.rows.single.ref, 'R-1');
    expect(a.performance.late, 1);
    final v = ReportView(a, en);
    for (final chart in v.distributions) {
      expect(chart.lines.where((l) => l.fraction == 1).length, 1);
    }
    expect(v.summary[1].lines.first.value, '1');
    expect(v.filters, contains(en.anQueryActive));
    expect(v.filters, isNot(contains('r-1')));
    expect(utf8.decode(csvReport(v)).split('\n').last, startsWith('R-1,'));
    expect(const Selection().apply(a.scope, now).length, 4);
  });
  test('each filter independently constrains the visible list', () {
    final s = analyze(sample()).scope;
    for (final f in const [
      Selection(type: HazardType.openManhole),
      Selection(status: ComplaintStatus.inProgress),
      Selection(severity: 5)
    ]) {
      expect(f.apply(s, now).single.ref, 'R-2');
    }
    expect(
        const Selection(authority: MunicipalityAuthority.rhd)
            .apply(s, now)
            .single
            .ref,
        'R-3');
  });
  test('UTF-8 BOM, localized data, UTC offset, duration and unavailable dates',
      () {
    final output = csvReport(ReportView(analyze(sample()), bn));
    expect(output.take(3), [239, 187, 191]);
    final csv = utf8.decode(output);
    expect(csv, contains(bn.typeOpenManhole));
    expect(csv, contains(bn.anUnknown));
    expect(csv, contains('2026-01-10T08:00:00+06:00'));
    expect(csv, contains(',1942.0,'));
    expect(csv.split('\n').length, 5);
    expect(
        utf8.decode(csvReport(ReportView(analyze([]), en))).split('\n').length,
        1);
  });
  test('existing encoder quotes commas, quotes and CRLF with guarded cells',
      () {
    final cells = ['a,b', '"q"', 'বাংলা\r\nabc'].map(spreadsheetCell).toList();
    expect(
        toCsv(['a', 'b', 'c'], [cells]), 'a,b,c\n"a,b","""q""","বাংলা\r\nabc"');
  });
  test(
      'formula protection covers control, BOM, invisible and whitespace bypasses',
      () {
    for (final prefix in [
      '',
      ' ',
      '\t\r\n\u0000',
      '\ufeff',
      '\u200b\u202e',
      '\u00a0\u2060'
    ]) {
      for (final op in ['=', '+', '-', '@', '＝', '＋', '－', '＠']) {
        final s = '$prefix${op}SUM(1,2)';
        expect(spreadsheetCell(s), "'$s");
      }
    }
    expect(spreadsheetCell(-2.5), -2.5);
    expect(spreadsheetCell('-2.5'), "'-2.5");
    expect(spreadsheetCell('R-3'), 'R-3');
  });
  test(
      'offline label, valid sync metadata, Bangla dates and decimal formatting',
      () {
    final data = analyze(sample());
    final view = ReportView(data, bn, online: false, lastSync: jan);
    expect(view.contextLines.map((line) => line.label), contains(bn.anOffline));
    expect(
        view.contextLines.singleWhere((line) => line.label == bn.anLast).value,
        view.stamp(jan));
    expect(view.stamp(jan), contains('জানু'));
    expect(latinDigits(view.number(12.3551)), '12.36');
    final future =
        ReportView(data, en, lastSync: now.add(const Duration(minutes: 5)));
    expect(
        future.contextLines
            .singleWhere((line) => line.label == en.anLast)
            .value,
        en.anUnknown);
  });
}
