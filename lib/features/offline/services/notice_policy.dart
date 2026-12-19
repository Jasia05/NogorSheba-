import 'dart:math';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../config/app_constants.dart';
import '../../../models/hazard_model.dart';
import '../../../models/user_role.dart';
import '../../../services/hazard_confirmation.dart';
import '../../../services/report_integrity.dart';
import '../../../state/demo_data.dart';
import '../../../state/hazard_store.dart';

bool sharedReport(HazardReport r, AppUser user) =>
    user.id.trim().isNotEmpty &&
    user.isOfficer == (user.authority != null) &&
    (!user.isOfficer || user.authority == r.authority) &&
    r.id.trim().isNotEmpty &&
    r.isUserSubmitted &&
    !isDemoReport(r) &&
    r.uploaded &&
    r.isSynced &&
    !r.hasPendingChanges &&
    r.latitude.abs() <= 90 &&
    r.longitude.abs() <= 180;

bool personal(HazardReport r, String uid) =>
    r.reporterId == uid || r.confirmedBy.contains(uid);

bool validFix(Position? fix, DateTime now) =>
    fix != null &&
    fix.latitude.abs() <= 90 &&
    fix.longitude.abs() <= 180 &&
    fix.accuracy > 0 &&
    fix.accuracy <= 30 &&
    !fix.timestamp.isAfter(now) &&
    now.difference(fix.timestamp) <= const Duration(seconds: 30);

/// One ledger per session scope. Never store coordinates, notification text,
/// photos, addresses or a movement history.
class NoticePolicy {
  final SharedPreferences prefs;
  final AppUser user;
  NoticePolicy(this.prefs, this.user);
  String get scope =>
      'notice.v1.${user.role.name}.${user.authority?.name}.${Uri.encodeComponent(user.id)}:';
  bool get established => prefs.getBool('${scope}ready') == true;
  Future<bool> finishPull() => prefs.setBool('${scope}ready', true);

  // RemoteChange only exists for a previously observed report. Reject
  // inconsistent history (e.g. a delayed acceptance following a repair).
  Future<bool> transition(RemoteChange change) async {
    final r = change.report;
    if (!sharedReport(r, user) ||
        !personal(r, user.id) ||
        change.previousStatus == r.status) {
      return false;
    }
    final event = r.history
        .where((e) =>
            e.kind != StatusEvent.fixConfirmed &&
            e.kind != StatusEvent.submitted)
        .fold<StatusEvent?>(null,
            (prev, e) => prev == null || e.at.isAfter(prev.at) ? e : prev);
    if (event != null) {
      final matches = switch (r.status) {
        ComplaintStatus.inProgress => event.kind == StatusEvent.accepted ||
            event.kind == StatusEvent.reopened,
        ComplaintStatus.pending => event.kind == StatusEvent.sentBack,
        ComplaintStatus.repaired => event.kind == StatusEvent.repaired,
      };
      if (!matches) return false;
    }
    final at = event?.at ??
        switch (r.status) {
          ComplaintStatus.inProgress => r.reopenedAt ?? r.acceptedAt,
          ComplaintStatus.repaired => r.resolvedAt,
          ComplaintStatus.pending => null,
        };
    final key = '${scope}status.${r.id}';
    final previous = prefs.getInt(key);
    final stamp = at?.microsecondsSinceEpoch;
    // With no ordering evidence accept at most one occurrence of each
    // transition per reopen cycle, never replace a dated high-water mark.
    if (stamp == null) {
      if (previous != null) return false;
      final fallback = '${scope}undated.${r.id}.${r.status.name}';
      if ((prefs.getInt(fallback) ?? -1) >= r.reopenCount) return false;
      if (!await prefs.setInt(fallback, r.reopenCount)) return false;
    } else {
      if (previous != null && stamp <= previous) return false;
      if (!await prefs.setInt(key, stamp)) return false;
    }
    return established && event?.by != user.id;
  }

  // Only the latest opaque tap handle is valid for a particular report.
  Future<String?> token(HazardReport r) async {
    final random = Random.secure();
    final token = List.generate(
            16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
    return await prefs.setString('${scope}tap.${r.id}', token) ? token : null;
  }

  String? resolve(String token, List<HazardReport> records) {
    if (token.length != 32 || user.isOfficer) return null;
    final matches = records
        .where((r) => prefs.getString('${scope}tap.${r.id}') == token)
        .toList();
    if (matches.length != 1) return null;
    final r = matches.single;
    return sharedReport(r, user) && personal(r, user.id) ? r.id : null;
  }

  Future<void> invalidateTaps() async {
    for (final key
        in prefs.getKeys().where((k) => k.startsWith('${scope}tap.'))) {
      await prefs.remove(key);
    }
  }
}

class ProximityPolicy {
  static const radius = kRideAlertMinMeters;
  static const cooldown = Duration(minutes: 15);
  static const exitRadius = radius + 50;
  final _inside = <String>{};
  final _last = <String, DateTime>{};
  DateTime? _previous;
  static bool eligible(HazardReport r, AppUser user) =>
      sharedReport(r, user) &&
      r.isOnMap &&
      r.type != HazardType.unknown &&
      r.severity >= 1 &&
      r.severity <= 5 &&
      isHighRiskHazard(r.type, r.severity);
  void suppress(String id, DateTime now) {
    _last[id] = now;
    _inside.add(id);
  }

  void reset() {
    _inside.clear();
    _last.clear();
    _previous = null;
  }

  HazardReport? evaluate(
      Iterable<HazardReport> rows, AppUser user, Position? fix, DateTime now,
      {required bool foreground,
      required bool ride,
      required bool enabled,
      required bool permitted}) {
    if (!foreground || ride || !enabled || !permitted || !validFix(fix, now)) {
      return null;
    }
    final p = fix!;
    _last
        .removeWhere((_, t) => t.isAfter(now) || now.difference(t) >= cooldown);
    final stillHere = <String>{};
    HazardReport? nearest;
    var best = double.infinity;
    for (final r in rows) {
      if (!eligible(r, user)) continue;
      final d = metersBetween(p.latitude, p.longitude, r.latitude, r.longitude);
      if (!d.isFinite || d > exitRadius) continue;
      if (_inside.contains(r.id)) {
        stillHere.add(r.id);
        continue;
      }
      if (d > radius + 1e-6) continue;
      stillHere.add(r.id);
      if (d < best && !_last.containsKey(r.id)) {
        nearest = r;
        best = d;
      }
    }
    _inside
      ..clear()
      ..addAll(stillHere);
    if (nearest == null ||
        (_previous != null &&
            !now.isBefore(_previous!) &&
            now.difference(_previous!) < const Duration(minutes: 1))) {
      return null;
    }
    _previous = now;
    _last[nearest.id] = now;
    return nearest;
  }
}
