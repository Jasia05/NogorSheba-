import 'dart:convert';
import 'dart:typed_data';

import '../../../services/evaluation.dart' show toCsv;
import '../models/analytics_data.dart';
import 'report_view.dart';

/// The existing CSV encoder handles quoting. Guard text before encoding to
/// prevent spreadsheet evaluation, including invisible prefix bypasses.
Object spreadsheetCell(Object? value) {
  if (value is num && value.isFinite) return value;
  final s = value?.toString() ?? '';
  final prefix = s.replaceFirst(
      RegExp(
          r'^[\s\x00-\x20\x7f-\x9f\u00ad\u061c\u180e\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]*'),
      '');
  return RegExp(r'^[=+\-@＝＋－＠]').hasMatch(prefix) ? "'$s" : s;
}

Uint8List csvReport(ReportView view) {
  final l = view.l;
  String instant(DateTime? dt) => dt == null
      ? l.anUnknown
      : '${civil(dt).toIso8601String().split(".").first}+06:00';
  Object duration(Duration? d) =>
      d == null ? l.anUnknown : d.inMicroseconds / Duration.microsecondsPerHour;
  final header = [
    l.anId,
    l.anType,
    l.severityWord,
    l.anStatus,
    l.anAuthority,
    l.anSource,
    l.anSubmitted,
    l.anResolved,
    '${l.anSubmitted} → ${l.anResolved} (${l.anHours})',
    '${l.anPendingAge} (${l.anHours})',
    l.anDeadline,
    '${l.anOverdue} (${l.anHours})'
  ];
  final csv = toCsv(header.map((s) => spreadsheetCell(s).toString()).toList(), [
    for (final r in view.data.rows)
      [
        r.ref ?? l.anUnknown,
        typeText(l, r.type),
        r.severity == 0 ? l.sevUnrated : r.severity,
        statusText(l, r.status),
        r.authority.shortName,
        view.source(r),
        instant(r.submitted),
        instant(r.resolved),
        duration(r.resolution),
        duration(r.age(view.data.now)),
        instant(r.deadline),
        duration(r.late(view.data.now))
      ].map(spreadsheetCell).toList()
  ]);
  return Uint8List.fromList(utf8.encode('\ufeff$csv'));
}
