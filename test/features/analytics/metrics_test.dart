import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'fixtures.dart';

void main() {
  const done = ComplaintStatus.repaired, working = ComplaintStatus.inProgress;
  DateTime after(int hours) => jan.add(Duration(hours: hours));
  test('Bangladesh midnight crosses a year on Monday', () {
    final midnight = DateTime.utc(2023, 12, 31, 18);
    final previous = midnight.subtract(const Duration(microseconds: 1));
    for (final p in Period.values) {
      expect(bucket(midnight, p), DateTime.utc(2024));
    }
    expect(bucket(previous, Period.week), DateTime.utc(2023, 12, 25));
    expect(bucket(previous, Period.month), DateTime.utc(2023, 12));
    expect(bucket(previous, Period.day), DateTime.utc(2023, 12, 31));
  });
  test('daily leap day, consecutive days and sparse periods stay ordered', () {
    final data = analyze([
      report(1, submitted: DateTime.utc(2024, 2, 28, 18)),
      report(2, submitted: DateTime.utc(2024, 2, 29, 18)),
      report(3, submitted: DateTime.utc(2024, 2, 29, 17))
    ]);
    expect(data.trends(Period.day).keys,
        [DateTime.utc(2024, 2, 29), DateTime.utc(2024, 3)]);
    expect(data.trends(Period.day).values.map((e) => e.submissions), [2, 1]);
    expect(data.trends(Period.week).values.single.submissions, 3);
    expect(data.trends(Period.month).length, 2);
  });
  test('trends group each event by its own date, including later repairs', () {
    final data = analyze(sample(), selection: Selection(from: jan, to: jan));
    final t = data.trends(Period.month);
    expect(t.keys, [for (int i = 1; i <= 4; i++) DateTime.utc(2026, i)]);
    expect(t.values.map((e) => e.repairs), [0, 1, 0, 1]);
    expect(t.values.map((e) => e.reopens), [0, 0, 1, 0]);
    expect(t.values.map((e) => e.submissions), [4, 0, 0, 0]);
  });
  test('status, type, severity distributions include local and unrated', () {
    final a =
        analyze([...sample(), report(6, severity: -1), report(7, severity: 6)]);
    expect(a.distribution(ComplaintStatus.values, (r) => r.status).values,
        [4, 1, 1]);
    expect(a.distribution(HazardType.values, (r) => r.type).values,
        [0, 1, 1, 4, 0]);
    expect(a.distribution([0, 1, 2, 3, 4, 5], (r) => r.severity).values,
        [2, 0, 3, 0, 0, 1]);
    expect(percent(2, 6), closeTo(33.3333, .001));
  });
  test('no evidence yields unavailable ratios and no synthetic dates', () {
    final a = analyze([]);
    expect(a.performance.repairRate, isNull);
    expect(a.performance.reopenRate, isNull);
    expect(a.performance.repair.hours, isNull);
    expect(a.performance.oldest, isNull);
    expect(a.trends(Period.month), isEmpty);
    expect(a.months, isEmpty);
  });
  test('missing, pre-submission and future resolution are never zero samples',
      () {
    final a = analyze([
      report(1, status: done),
      report(2, status: done, resolved: after(-1)),
      report(3, status: done, resolved: now.add(const Duration(seconds: 1)))
    ]);
    expect(a.noRepairDate, 3);
    expect(a.performance.repaired, 3);
    expect(a.performance.resolution.n, 0);
    expect(a.performance.resolution.hours, isNull);
    expect(a.months, isEmpty);
  });
  test(
      'two separate means, including measured zero and excluding invalid acceptance',
      () {
    final p = analyze([
      report(1, status: done, resolved: after(10), accepted: after(3)),
      report(2, status: done, resolved: jan, accepted: jan),
      report(3, status: done, resolved: after(2), accepted: after(4)),
      report(4, status: done, resolved: after(8), accepted: after(-1)),
      report(5, status: done, resolved: after(5)),
      report(6, status: working, resolved: after(5))
    ]).performance;
    expect(p.resolution.n, 5);
    expect(p.resolution.hours, 5);
    expect(p.repair.n, 2);
    expect(p.repair.hours, 3.5);
  });
  test(
      'invalid submission timestamps are not bucketed and cannot pass range filters',
      () {
    final input = [
      report(1, submitted: now.add(const Duration(hours: 1))),
      report(2, submitted: DateTime.utc(1970))
    ];
    final a = analyze(input);
    expect(a.undated, 2);
    expect(a.performance.pending.n, 0);
    expect(a.trends(Period.day), isEmpty);
    expect(analyze(input, selection: Selection(to: now)).rows, isEmpty);
  });
  test(
      'pending age bins use elapsed days and exclude working, repaired and unsynced',
      () {
    final a = analyze([
      for (final h in [0, 23, 24, 144, 168, 720])
        report(h, submitted: now.subtract(Duration(hours: h))),
      report(1, status: working),
      report(2, status: done),
      report(3, local: true)
    ]);
    final p = a.performance;
    expect(p.pending.n, 6);
    expect(p.ages, [2, 2, 1, 1]);
    expect(p.oldest, const Duration(days: 30));
    expect(p.pending.hours, 1079 / 6);
    expect(a.rows.firstWhere((r) => r.ref == 'R-23').age(now),
        const Duration(hours: 23));
  });
  test(
      'strict deadlines exclude repaired, absent, pre-submission, stale and equal times',
      () {
    final a = analyze([
      report(1, deadline: now),
      report(2, deadline: after(-1)),
      report(3),
      report(4, deadline: jan, status: done),
      report(5, status: working, deadline: after(2), reopens: 1)
        ..reopenedAt = after(4),
      report(6,
          status: working,
          deadline: now.subtract(const Duration(hours: 3)),
          reopens: 1)
        ..reopenedAt = after(2)
    ]);
    expect(a.performance.deadlines, 2);
    expect(a.performance.late, 1);
    final late = const Selection(overdue: true).apply(a.scope, now).single;
    expect(late.ref, 'R-6');
    expect(late.late(now), const Duration(hours: 3));
  });
  test('reopenFix retains old resolvedAt, never counted as currently repaired',
      () {
    final r = report(1,
        status: done,
        resolved: after(2),
        accepted: after(1),
        events: [StatusEvent(StatusEvent.repaired, after(2))]);
    HazardStore([r]).reopenFix(r, 'a', now: after(4));
    expect(r.resolvedAt, after(2));
    expect(r.wasReopened, isTrue);
    expect(analyze([r]).rows, isEmpty);
    r
      ..verdictDirty = false
      ..syncStatus = SyncStatus.synced;
    final a = analyze([r]);
    expect(a.rows.single.resolved, isNull);
    expect(a.performance.repaired, 0);
    expect(a.performance.repair.n, 0);
    expect(a.performance.resolution.n, 0);
    expect(a.months.values.single.events, 1);
    expect(a.performance.reopenRate, 100);
  });
  test(
      'reopen events, unique complaints and eligible denominator are independent',
      () {
    final e = StatusEvent(StatusEvent.reopened, after(4));
    final a = analyze([
      report(1,
          status: working,
          events: [e, e, StatusEvent(StatusEvent.reopened, after(6))]),
      report(2, status: done, reopens: 3),
      report(3, status: done),
      report(4)
    ]);
    expect(a.performance.reopened, 2);
    expect(a.performance.events, 5);
    expect(a.performance.eligible, 3);
    expect(a.performance.reopenRate, closeTo(66.6667, .001));
    expect(a.undatedReopens, 3);
    expect(a.trends(Period.day).values.single.reopens, 2);
  });
  test(
      'monthly repairs deduplicate per ID and millisecond, use latest duration and cohort through month',
      () {
    final a = analyze([
      report(1, status: done, resolved: after(48), events: [
        StatusEvent(StatusEvent.repaired, after(48)),
        StatusEvent(StatusEvent.repaired, after(24)),
        StatusEvent(StatusEvent.reopened, after(30)),
        StatusEvent(StatusEvent.repaired,
            after(24).add(const Duration(microseconds: 20))),
        StatusEvent(StatusEvent.repaired, after(-1))
      ]),
      report(2, status: done, resolved: after(24)),
      report(3, submitted: DateTime.utc(2026, 2)),
      report(4),
      report(5, local: true)
    ]);
    final month = a.months.values.single;
    expect(month.unique, 2);
    expect(month.events, 3);
    expect(month.eligible, 3);
    expect(month.rate, closeTo(66.6667, .001));
    expect(month.average.hours, 36);
  });
  test(
      'same ID can contribute to two months without double counting a matching fallback',
      () {
    final feb = DateTime.utc(2026, 2, 2);
    final a = analyze([
      report(1, status: done, resolved: feb, events: [
        StatusEvent(StatusEvent.repaired, after(24)),
        StatusEvent(StatusEvent.reopened, after(48)),
        StatusEvent(StatusEvent.repaired, feb)
      ])
    ]);
    expect(a.months.values.map((m) => m.events), [1, 1]);
    expect(a.performance.repaired, 1);
  });
  test('a rolled back reopen timestamp alone cannot prove an event', () {
    final r = report(1, status: done, resolved: after(1));
    HazardStore([r]).reopenFix(r, 'a', now: after(6));
    HazardStore.undoVerdict(r);
    r.syncStatus = SyncStatus.synced;
    expect(r.reopenedAt, isNotNull);
    final p = analyze([r]).performance;
    expect(p.reopened, 0);
    expect(p.events, 0);
  });
  test('partial history supplements a dated final repair only across a reopen',
      () {
    final r = report(1, status: done, resolved: after(50), reopens: 1, events: [
      StatusEvent(StatusEvent.repaired, after(2)),
      StatusEvent(StatusEvent.reopened, after(8))
    ]);
    expect(analyze([r]).months.values.single.events, 2);
    r.status = working;
    r.estimatedCompletion = after(4);
    expect(analyze([r]).performance.deadlines, 0);
  });
}
