import 'dart:math' as math;
import 'package:intl/intl.dart';

import '../../../l10n/l10n.dart';
import '../../../state/app_settings.dart';
import '../models/analytics_data.dart';
import 'metrics.dart';

class Line {
  final String label, value;
  final double? fraction;
  final Object? category;
  const Line(this.label, [this.value = '', this.fraction, this.category]);
}

class Section {
  final String heading;
  final List<Line> lines;
  const Section(this.heading, this.lines);
}

/// One localized read model for the dashboard, CSV and paginated report.
class ReportView {
  final Analysis data;
  final AppLocalizations l;
  final Period period;
  final DateTime? lastSync;
  final bool? online;
  ReportView(this.data, this.l,
      {this.period = Period.month, this.lastSync, this.online});
  late final _lang = l.localeName.startsWith('bn') ? 'bn' : 'en';
  late final _number = NumberFormat(
      '0.##', _lang == 'bn' && appSettings.banglaDigits ? 'bn' : 'en');
  String number(num value) => _number.format(value);
  String date(DateTime wall, [String pattern = 'd MMM y']) {
    final text = DateFormat(pattern, _lang).format(wall);
    return appSettings.banglaDigits ? text : latinDigits(text);
  }

  String stamp(DateTime? dt) =>
      dt == null ? l.anUnknown : date(civil(dt), 'd MMM y, HH:mm');
  String get scope => data.scope.assigned == null
      ? l.anMine
      : '${l.anAssigned} · ${data.scope.assigned!.shortName}';
  String get range {
    final f = data.filters;
    return f.from == null && f.to == null
        ? l.anAllDates
        : '${f.from == null ? l.anAll : date(f.from!)} – ${f.to == null ? l.anAll : date(f.to!)}';
  }

  String get filters {
    final f = data.filters;
    // Never echo arbitrary search input into a shared file.
    final values = [
      if (f.type != null) typeText(l, f.type!),
      if (f.severity != null) severityText(l, f.severity!),
      if (f.status != null) statusText(l, f.status!),
      if (f.authority != null) f.authority!.shortName,
      if (f.overdue) l.anDueOnly,
      if (f.search.trim().isNotEmpty) l.anQueryActive
    ];
    return values.isEmpty ? l.anAll : values.join(' · ');
  }

  String source(Observation row) => row.official
      ? l.anOfficial
      : row.failed
          ? l.anFailed
          : l.anLocal;
  String rate(int n, int count) => count == 0
      ? l.anUnknown
      : '${number(percent(n, count)!)}% (${number(n)}/${number(count)})';
  String hours(Duration? d) => d == null
      ? l.anUnknown
      : '${number(d.inMicroseconds / Duration.microsecondsPerHour)} ${l.anHours}';
  String mean(Mean m) => m.n == 0
      ? l.anUnknown
      : '${number(m.hours!)} ${l.anHours} · ${l.anSample} ${number(m.n)}';
  List<Line> get contextLines => [
        Line(l.anGenerated, stamp(data.now)),
        Line(l.anScope, scope),
        Line(l.anPeriod, range),
        Line(l.anFilters, filters),
        Line(l.anLast,
            validInstant(lastSync, data.now) ? stamp(lastSync) : l.anUnknown),
        Line(online == false ? l.anOffline : l.anCached),
        Line(l.anCoverage)
      ];
  Section get overview => Section(l.anOverview, [
        Line(l.anResults, number(data.rows.length)),
        Line(l.anOfficial, number(data.performance.n)),
        Line(l.anLocal, number(data.local)),
        if (data.undated > 0) Line(l.anUndated, number(data.undated)),
        Line(l.anLocalNote),
        if (data.rows.isEmpty) Line(l.anEmpty)
      ]);
  Section _dist<T extends Object>(
          String title, Map<T, int> counts, String Function(T) label) =>
      Section(
          title,
          data.rows.isEmpty
              ? [Line(l.anEmpty)]
              : [
                  for (final e in counts.entries)
                    Line(
                        label(e.key),
                        '${number(e.value)} · ${number(percent(e.value, data.rows.length)!)}%',
                        e.value / data.rows.length,
                        e.key)
                ]);
  List<Section> get distributions => [
        _dist(l.anType, data.distribution(HazardType.values, (r) => r.type),
            (t) => typeText(l, t)),
        _dist(
            l.severityWord,
            data.distribution([1, 2, 3, 4, 5, 0], (r) => r.severity),
            (s) => severityText(l, s)),
        _dist(
            l.anStatus,
            data.distribution(ComplaintStatus.values, (r) => r.status),
            (s) => statusText(l, s))
      ];
  List<Line> _score(Performance p) => [
        Line(l.anOfficial, number(p.n)),
        for (final status in ComplaintStatus.values)
          Line(statusText(l, status), number(p.count(status))),
        Line(l.anRepairRate, rate(p.repaired, p.n)),
        Line(l.anAverage, mean(p.resolution)),
        Line(l.anWork, mean(p.repair)),
        Line(l.anReopened, number(p.reopened)),
        Line(l.anReopenEvents, number(p.events)),
        Line(l.anReopenRate, rate(p.reopened, p.eligible))
      ];
  Section get performance {
    final p = data.performance;
    return Section(
        l.anPerf,
        p.n == 0
            ? [Line(l.anNoOfficial)]
            : [
                ..._score(p),
                Line(l.anDefinition),
                Line(l.anMeanAge, mean(p.pending)),
                Line(l.anOldest, hours(p.oldest)),
                if (p.pending.n > 0) ...[
                  Line(l.anAges, p.ages.map(number).join(' · ')),
                  Line(l.anBuckets)
                ],
                Line(l.anDeadlines, number(p.deadlines)),
                Line(l.anOverdue,
                    p.deadlines == 0 ? l.anUnknown : number(p.late)),
                if (data.noRepairDate > 0)
                  Line(l.anMissingRepairs, number(data.noRepairDate)),
                if (data.undatedReopens > 0)
                  Line(l.anMissingReopens, number(data.undatedReopens)),
              ]);
  }

  List<Section> get comparison {
    final authorities = data.authorities;
    return [
      Section(l.anCompare, [
        Line(authorities.isEmpty
            ? l.anNoOfficial
            : authorities.length == 1
                ? l.anOnlyOne
                : l.anCompareNote)
      ]),
      for (final a in authorities)
        Section(authorityText(l, a), _score(data.forAuthority(a)))
    ];
  }

  String periodLabel(Period p) => switch (p) {
        Period.day => l.anDay,
        Period.week => l.anWeek,
        Period.month => l.anMonth
      };
  Section get trends {
    final entries = data.trends(period).entries.toList();
    final maximum = entries.fold<int>(
        1,
        (v, e) => math.max(
            v,
            math.max(e.value.submissions,
                math.max(e.value.repairs, e.value.reopens))));
    final series = <String, int Function(Trend)>{
      l.anFiled: (t) => t.submissions,
      l.anRepairEvents: (t) => t.repairs,
      l.anReopenEvents: (t) => t.reopens
    };
    return Section('${l.anHistory} · ${periodLabel(period)}', [
      Line(l.anSeries),
      if (entries.isEmpty) Line(l.anNoDates),
      for (final e in entries) ...[
        Line(l.anMonthStart,
            date(e.key, period == Period.month ? 'MMM y' : 'd MMM y')),
        for (final entry in series.entries)
          if (entry.value(e.value) > 0)
            Line(entry.key, number(entry.value(e.value)),
                entry.value(e.value) / maximum, entry.key)
      ]
    ]);
  }

  Section get monthly => Section(l.anMonthly, [
        Line(l.anMonthNote),
        if (data.months.isEmpty) Line(l.anNoDates),
        for (final e in data.months.entries) ...[
          Line(date(e.key, 'MMMM y'),
              '${number(e.value.unique)} · ${l.anUnique}'),
          Line(l.anRepairEvents, number(e.value.events)),
          Line(l.anRate, rate(e.value.unique, e.value.eligible),
              e.value.rate == null ? null : e.value.rate! / 100),
          Line(l.anAverage, mean(e.value.average))
        ]
      ]);
  List<Section> get summary => [
        Section(l.anTitle, contextLines),
        overview,
        ...distributions,
        performance,
        ...comparison,
        trends,
        monthly
      ];
}
