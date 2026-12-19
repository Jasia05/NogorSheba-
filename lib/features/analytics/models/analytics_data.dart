import 'dart:math' as math;
import 'dart:ui' show Locale;
import '../../../l10n/l10n.dart';
import '../../../models/hazard_model.dart';
import '../../../models/user_role.dart';
import '../../../state/demo_data.dart';

export '../../../models/hazard_model.dart'
    show HazardType, ComplaintStatus, ComplaintStatusInfo, HazardTypeInfo;
export '../../../models/user_role.dart'
    show AppUser, MunicipalityAuthority, MunicipalityAuthorityInfo, UserRole;

enum Period { day, week, month }

/// Calendar labels use UTC containers for Bangladesh civil dates. Durations
/// always use the original instants, independent of the device time zone.
DateTime civil(DateTime at) => at.toUtc().add(const Duration(hours: 6));
DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
DateTime bucket(DateTime at, Period period) {
  final day = dateOnly(civil(at));
  return switch (period) {
    Period.day => day,
    Period.week => day.subtract(Duration(days: day.weekday - DateTime.monday)),
    Period.month => DateTime.utc(day.year, day.month),
  };
}

bool validInstant(DateTime? at, DateTime now) =>
    at != null && at.millisecondsSinceEpoch > 0 && !at.isAfter(now);

String typeText(AppLocalizations l, HazardType t) => switch (t) {
      HazardType.severePothole => l.typeSeverePothole,
      HazardType.openManhole => l.typeOpenManhole,
      HazardType.waterloggedRoad => l.typeWaterlogging,
      HazardType.roadCrack => l.typeRoadCrack,
      HazardType.unknown => l.typeUnknown
    };
String statusText(AppLocalizations l, ComplaintStatus s) => switch (s) {
      ComplaintStatus.pending => l.statusPendingShort,
      ComplaintStatus.inProgress => l.statusInProgressShort,
      ComplaintStatus.repaired => l.statusRepairedShort
    };
String authorityText(AppLocalizations l, MunicipalityAuthority a) =>
    switch (a) {
      MunicipalityAuthority.dncc => l.authorityDncc,
      MunicipalityAuthority.dscc => l.authorityDscc,
      MunicipalityAuthority.ccc => l.authorityCcc,
      MunicipalityAuthority.rhd => l.authorityRhd
    };
String severityText(AppLocalizations l, int value) => [
      l.sevUnrated,
      l.sevVeryLow,
      l.sevLow,
      l.sevMedium,
      l.sevHigh,
      l.sevCritical
    ][value];
String normalize(String value) => latinDigits(value
    .toLowerCase()
    .trim()
    .replaceAll(RegExp(r'[\u200b-\u200d\ufeff]'), '')
    .replaceAll(RegExp(r'\s+'), ' '));

/// Allowlist of search/export fields. Never retain a raw report, actor or free text.
class Observation {
  final String? ref;
  final MunicipalityAuthority authority;
  final HazardType type;
  final int severity;
  final ComplaintStatus status;
  final bool official, failed;
  final DateTime? submitted, accepted, resolved, deadline;
  final List<DateTime> repairs, reopens;
  final int reopenCount;
  Observation._(HazardReport r, DateTime now, this.official)
      : ref = _publicId.hasMatch(r.id) && r.id != r.reporterId ? r.id : null,
        authority = r.authority,
        type = r.type,
        severity = r.severity >= 1 && r.severity <= 5 ? r.severity : 0,
        status = r.status,
        failed = r.syncStatus == SyncStatus.failed,
        submitted = validInstant(r.timestamp, now) ? r.timestamp : null,
        accepted = _pair(r, r.acceptedAt, now),
        resolved = r.status == ComplaintStatus.repaired
            ? _pair(r, r.resolvedAt, now)
            : null,
        deadline = _deadline(r, now),
        repairs = _events(r, now, StatusEvent.repaired),
        reopens = _events(r, now, StatusEvent.reopened),
        reopenCount = math.max(0, r.reopenCount);
  static final _publicId =
      RegExp(r'^(?:CITIZEN-\d{13,17}-[0-9a-fA-F]{8}|R-\d{1,8})$');
  static DateTime? _pair(HazardReport r, DateTime? dt, DateTime now) =>
      validInstant(dt, now) &&
              validInstant(r.timestamp, now) &&
              !dt!.isBefore(r.timestamp)
          ? dt
          : null;
  static DateTime? _deadline(HazardReport r, DateTime now) {
    final due = r.estimatedCompletion;
    if (r.status == ComplaintStatus.repaired ||
        due == null ||
        !validInstant(r.timestamp, now) ||
        due.isBefore(r.timestamp)) {
      return null;
    }
    final restarts = _events(r, now, StatusEvent.reopened);
    if (r.wasReopened && restarts.isEmpty) return null;
    if (restarts.isNotEmpty && due.isBefore(restarts.last)) return null;
    return due;
  }

  static List<DateTime> _events(HazardReport r, DateTime now, String kind) {
    final events = <String, DateTime>{};
    for (final e in r.history) {
      if (e.kind == kind && _pair(r, e.at, now) != null) events[e.key] = e.at;
    }
    // Legacy rows can carry an explicit date without an event log. Never
    // synthesize an event using submission time or a stale reopen resolution.
    final fallback = kind == StatusEvent.repaired
        ? (r.status == ComplaintStatus.repaired ? r.resolvedAt : null)
        // undoVerdict can leave a timestamp after rolling back a reopen.
        : (r.wasReopened ? r.reopenedAt : null);
    if (_pair(r, fallback, now) != null &&
        (events.isEmpty ||
            (kind == StatusEvent.reopened && r.reopenCount > events.length) ||
            (kind == StatusEvent.repaired &&
                r.history.any((e) =>
                    e.kind == StatusEvent.reopened &&
                    e.at.isBefore(fallback!) &&
                    events.values.every((at) => at.isBefore(e.at)))))) {
      events[StatusEvent(kind, fallback!).key] = fallback;
    }
    return List.unmodifiable(events.values.toList()..sort());
  }

  Duration? get resolution => resolved?.difference(submitted!);
  Duration? get repairTime =>
      resolved != null && accepted != null && !resolved!.isBefore(accepted!)
          ? resolved!.difference(accepted!)
          : null;
  Duration? age(DateTime now) =>
      status == ComplaintStatus.pending && submitted != null
          ? now.difference(submitted!)
          : null;
  Duration? late(DateTime now) => deadline != null && deadline!.isBefore(now)
      ? now.difference(deadline!)
      : null;
  int get reopenEvents => math.max(reopenCount, reopens.length);
  bool get eligible =>
      status == ComplaintStatus.repaired ||
      repairs.isNotEmpty ||
      reopenEvents > 0;
  String terms(AppLocalizations l) =>
      '${typeText(l, type)} ${statusText(l, status)} ${authorityText(l, authority)} ${severityText(l, severity)}';
}

class Scope {
  final MunicipalityAuthority? assigned;
  final List<Observation> rows;
  Scope._(this.assigned, List<Observation> values)
      : rows = List.unmodifiable(values);
  static bool valid(AppUser? user, String? firebaseUid) =>
      user != null &&
      user.id.trim().isNotEmpty &&
      user.id == firebaseUid &&
      user.isOfficer == (user.authority != null);
  factory Scope.select(AppUser user, String? firebaseUid,
      Iterable<HazardReport> reports, DateTime now) {
    if (!valid(user, firebaseUid)) throw StateError('Session unavailable');
    final values = <String, Observation>{};
    for (final r in reports) {
      if (!r.isUserSubmitted || isDemoReport(r) || r.id.trim().isEmpty) {
        continue;
      }
      final official = r.uploaded && r.isSynced && !r.hasPendingChanges;
      if (user.isOfficer) {
        if (r.authority != user.authority || !official) continue;
      } else {
        // Only the author's own submissions, never cached reports they witnessed.
        if (r.reporterId != user.id) continue;
        // Uploaded documents can contain another session's unsynced officer edits.
        if (!official &&
            (r.uploaded ||
                r.statusDirty ||
                r.wasReopened ||
                r.reopenedAt != null ||
                r.resolvedAt != null ||
                r.acceptedAt != null ||
                r.estimatedCompletion != null ||
                r.history.any((e) => e.kind != StatusEvent.submitted) ||
                r.verdictDirty ||
                r.pendingWitness != null ||
                r.pendingConfirmations > 0 ||
                r.confirmedBy.isNotEmpty ||
                r.status != ComplaintStatus.pending)) {
          continue;
        }
      }
      if (!values.containsKey(r.id) || official && !values[r.id]!.official) {
        values[r.id] = Observation._(r, now, official);
      }
    }
    return Scope._(user.authority, values.values.toList());
  }
}

class Selection {
  final DateTime? from, to;
  final HazardType? type;
  final ComplaintStatus? status;
  final MunicipalityAuthority? authority;
  final int? severity;
  final bool overdue;
  final String search;
  const Selection(
      {this.from,
      this.to,
      this.type,
      this.status,
      this.authority,
      this.severity,
      this.overdue = false,
      this.search = ''});
  bool get valid =>
      from == null || to == null || !dateOnly(from!).isAfter(dateOnly(to!));
  bool get active =>
      from != null ||
      to != null ||
      type != null ||
      status != null ||
      authority != null ||
      severity != null ||
      overdue ||
      search.trim().isNotEmpty;
  List<Observation> apply(Scope scope, DateTime now) {
    if (!valid) throw ArgumentError('Invalid range');
    final query = normalize(search);
    final languages = [
      lookupAppLocalizations(const Locale('en')),
      lookupAppLocalizations(const Locale('bn'))
    ];
    return scope.rows.where((r) {
      if (type != null && type != r.type ||
          status != null && status != r.status ||
          severity != null && severity != r.severity ||
          authority != null && authority != r.authority ||
          overdue && r.late(now) == null) {
        return false;
      }
      if (from != null || to != null) {
        if (r.submitted == null) return false;
        final day = bucket(r.submitted!, Period.day);
        if (from != null && day.isBefore(dateOnly(from!)) ||
            to != null && day.isAfter(dateOnly(to!))) {
          return false;
        }
      }
      if (query.isEmpty) return true;
      final terms = normalize([
        r.ref ?? '',
        r.authority.shortName,
        for (final l in languages) r.terms(l)
      ].join(' '));
      return query.split(' ').every(terms.contains);
    }).toList()
      ..sort((a, b) => (b.submitted?.millisecondsSinceEpoch ?? 0)
          .compareTo(a.submitted?.millisecondsSinceEpoch ?? 0));
  }
}
