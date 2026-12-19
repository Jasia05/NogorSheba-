import 'dart:collection';
import '../models/analytics_data.dart';

double? percent(int part, int total) => total == 0 ? null : 100 * part / total;

class Mean {
  final List<Duration> values;
  Mean(Iterable<Duration?> input)
      : values = input.whereType<Duration>().toList();
  int get n => values.length;
  double? get hours => n == 0
      ? null
      : values.fold<int>(0, (a, b) => a + b.inMicroseconds) /
          n /
          Duration.microsecondsPerHour;
}

class Performance {
  final List<Observation> records;
  final DateTime now;
  Performance(Iterable<Observation> rows, this.now)
      : records = rows.where((r) => r.official).toList();
  int get n => records.length;
  int count(ComplaintStatus status) =>
      records.where((r) => r.status == status).length;
  int get repaired => count(ComplaintStatus.repaired);
  double? get repairRate => percent(repaired, n);
  int get reopened => records.where((r) => r.reopenEvents > 0).length;
  int get events => records.fold(0, (a, b) => a + b.reopenEvents);
  int get eligible => records.where((r) => r.eligible).length;
  double? get reopenRate => percent(reopened, eligible);
  Mean get resolution => Mean(records.map((r) => r.resolution));
  Mean get repair => Mean(records.map((r) => r.repairTime));
  late final pending = Mean(records.map((r) => r.age(now)));
  Duration? get oldest =>
      pending.n == 0 ? null : pending.values.reduce((a, b) => a > b ? a : b);
  int get late => records.where((r) => r.late(now) != null).length;
  int get deadlines => records.where((r) => r.deadline != null).length;
  List<int> get ages => [
        for (final range in [(0, 1), (1, 7), (7, 30), (30, 1 << 30)])
          pending.values
              .where((d) => d.inDays >= range.$1 && d.inDays < range.$2)
              .length
      ];
}

class Trend {
  int submissions = 0, repairs = 0, reopens = 0;
}

class RepairMonth {
  int eligible = 0, events = 0;
  final Map<Observation, Duration> _latest = {};
  int get unique => _latest.length;
  double? get rate => percent(unique, eligible);
  Mean get average => Mean(_latest.values);
}

class Analysis {
  final Scope scope;
  final Selection filters;
  final DateTime now;
  final List<Observation> rows;
  Analysis(this.scope, this.filters, this.now)
      : rows = List.unmodifiable(filters.apply(scope, now));
  late final performance = Performance(rows, now);
  int get local => rows.length - performance.n;
  int get undated => rows.where((r) => r.submitted == null).length;
  int get noRepairDate => performance.records
      .where((r) => r.status == ComplaintStatus.repaired && r.resolved == null)
      .length;
  int get undatedReopens =>
      performance.events -
      performance.records.fold<int>(0, (a, r) => a + r.reopens.length);
  List<MunicipalityAuthority> get authorities => MunicipalityAuthority.values
      .where((a) => performance.records.any((r) => r.authority == a))
      .toList();
  Performance forAuthority(MunicipalityAuthority a) =>
      Performance(rows.where((r) => r.authority == a), now);
  Map<T, int> distribution<T>(Iterable<T> keys, T Function(Observation) value) {
    final result = {for (final k in keys) k: 0};
    for (final r in rows) {
      result.update(value(r), (n) => n + 1);
    }
    return result;
  }

  SplayTreeMap<DateTime, Trend> trends(Period period) {
    final map = SplayTreeMap<DateTime, Trend>();
    Trend point(DateTime dt) => map.putIfAbsent(bucket(dt, period), Trend.new);
    for (final row in rows) {
      if (row.submitted != null) point(row.submitted!).submissions++;
      if (!row.official) continue;
      for (final d in row.repairs) {
        point(d).repairs++;
      }
      for (final d in row.reopens) {
        point(d).reopens++;
      }
    }
    return map;
  }

  /// Only dated repair months. The denominator is the accumulated filtered,
  /// synchronized submission cohort through that month, not a city target.
  late final months = _monthly();
  SplayTreeMap<DateTime, RepairMonth> _monthly() {
    final map = SplayTreeMap<DateTime, RepairMonth>();
    final starts = <DateTime>[];
    for (final row in performance.records) {
      if (row.submitted == null) continue;
      starts.add(bucket(row.submitted!, Period.month));
      for (final date in row.repairs) {
        final month =
            map.putIfAbsent(bucket(date, Period.month), RepairMonth.new);
        month.events++;
        month._latest[row] = date.difference(row.submitted!);
      }
    }
    starts.sort();
    var i = 0;
    for (final item in map.entries) {
      while (i < starts.length && !starts[i].isAfter(item.key)) {
        i++;
      }
      item.value.eligible = i;
    }
    return map;
  }
}
