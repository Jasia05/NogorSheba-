import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../models/user_role.dart';
import 'report_integrity.dart';
import '../l10n/l10n.dart';

// মেরামতের জবাবদিহি: টাইমলাইন, কতদিন খোলা, নাগরিকের যাচাই, সিটি স্কোরকার্ড।
// UI ছাড়া, তাই টেস্ট করা সহজ।

/// রিপোর্টের টাইমলাইন। পুরোনো রিপোর্টে ইতিহাস না থাকলে যা জানা আছে তা থেকে বানানো।
List<StatusEvent> timelineOf(HazardReport r) {
  final events = [...r.history];
  if (!events.any((e) => e.kind == StatusEvent.submitted)) {
    events
        .add(StatusEvent(StatusEvent.submitted, r.timestamp, by: r.reporterId));
  }
  if (r.history.isEmpty) {
    if (r.status != ComplaintStatus.pending && r.acceptedAt != null) {
      events.add(StatusEvent(StatusEvent.accepted, r.acceptedAt!));
    }
    if (r.status == ComplaintStatus.repaired && r.resolvedAt != null) {
      events.add(StatusEvent(StatusEvent.repaired, r.resolvedAt!));
    }
  }
  return events..sort((a, b) => a.at.compareTo(b.at));
}

String eventLabel(String kind) => switch (kind) {
      StatusEvent.submitted => tr.evSubmitted,
      StatusEvent.accepted => tr.evAccepted,
      StatusEvent.sentBack => tr.evSentBack,
      StatusEvent.repaired => tr.evRepaired,
      StatusEvent.reopened => tr.evReopened,
      StatusEvent.fixConfirmed => tr.evFixConfirmed,
      _ => kind,
    };

/// রিপোর্ট থেকে এখন পর্যন্ত (বা মেরামত পর্যন্ত) কতদিন।
int daysOpen(HazardReport r, DateTime now) {
  final end = r.status == ComplaintStatus.repaired && r.resolvedAt != null
      ? r.resolvedAt!
      : now;
  final d = end.difference(r.timestamp).inDays;
  return d < 0 ? 0 : d;
}

enum FixOutcome {
  notRepaired,
  awaitingReporter,
  confirmed,
  autoConfirmed,
  reopened
}

FixOutcome fixOutcome(HazardReport r, DateTime now) {
  if (r.status != ComplaintStatus.repaired) {
    return r.fixVerdict == 'reopened'
        ? FixOutcome.reopened
        : FixOutcome.notRepaired;
  }
  if (r.fixVerdict == 'confirmed') return FixOutcome.confirmed;
  final repairedAt = r.resolvedAt ?? r.timestamp;
  return now.difference(repairedAt) > kFixVerdictWindow
      ? FixOutcome.autoConfirmed
      : FixOutcome.awaitingReporter;
}

/// রিপোর্টকারী এখন "সত্যিই ঠিক হয়েছে?" উত্তর দিতে পারেন কি না।
bool canAnswerFix(HazardReport r, String? uid, DateTime now) =>
    uid != null &&
    r.reporterId == uid &&
    fixOutcome(r, now) == FixOutcome.awaitingReporter;

/// মেরামতের প্রমাণের ছবি গ্রহণযোগ্য না হলে কারণ।
String? repairProofProblem(
  HazardReport r, {
  required double? latitude,
  required double? longitude,
  required double? accuracy,
  required DateTime? photoAt,
  required DateTime now,
}) {
  if (photoAt == null) return tr.proofTakePhoto;
  final age = photoAgeProblem(photoAt, now);
  if (age != null) return age;
  if (latitude == null || longitude == null) return tr.proofNoGps;
  final gps = gpsAccuracyProblem(accuracy);
  if (gps != null) return gps;
  final d = metersBetween(latitude, longitude, r.latitude, r.longitude);
  if (d > kRepairProofMaxDistanceMeters) {
    return tr.proofTooFar(
        num0(d.round()), num0(kRepairProofMaxDistanceMeters.round()));
  }
  return null;
}

/// একটি কর্তৃপক্ষের জবাবদিহির হিসাব।
class AuthorityScore {
  final MunicipalityAuthority authority;
  final int total, open, repaired, reopened;

  /// গ্রহণ → মেরামত গড় দিন (জানা না থাকলে null)।
  final double? avgDaysToRepair;

  /// মেরামতের কত শতাংশ টিকেছে: সফল (নিশ্চিত বা ৭ দিনে আপত্তি নেই) ÷ (সফল + আবার খোলা)।
  /// null = এখনও কোনো ফল নেই।
  final double? fixConfirmedPct;

  /// সবচেয়ে পুরোনো খোলা অভিযোগ (পুরোনো আগে)।
  final List<HazardReport> oldestOpen;

  const AuthorityScore({
    required this.authority,
    required this.total,
    required this.open,
    required this.repaired,
    required this.reopened,
    required this.avgDaysToRepair,
    required this.fixConfirmedPct,
    required this.oldestOpen,
  });
}

AuthorityScore scoreFor(MunicipalityAuthority authority,
    Iterable<HazardReport> reports, DateTime now) {
  final mine = reports
      .where((r) => r.isUserSubmitted && r.authority == authority)
      .toList();
  final repaired =
      mine.where((r) => r.status == ComplaintStatus.repaired).toList();
  final durations = [
    for (final r in repaired)
      if (r.acceptedAt != null && r.resolvedAt != null)
        r.resolvedAt!.difference(r.acceptedAt!).inHours / 24,
  ];
  // প্রতিটি "ঠিক হয়নি" একটি ব্যর্থ মেরামত; নিশ্চিত/৭ দিনে আপত্তি নেই = সফল মেরামত
  final good = mine
      .where((r) => switch (fixOutcome(r, now)) {
            FixOutcome.confirmed || FixOutcome.autoConfirmed => true,
            _ => false,
          })
      .length;
  final failed = mine.fold<int>(0, (n, r) => n + r.reopenCount);
  final open = mine.where((r) => r.isActiveHazard).toList()
    ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  return AuthorityScore(
    authority: authority,
    total: mine.length,
    open: open.length,
    repaired: repaired.length,
    reopened: mine.where((r) => r.wasReopened).length,
    avgDaysToRepair: durations.isEmpty
        ? null
        : durations.reduce((a, b) => a + b) / durations.length,
    fixConfirmedPct: good + failed == 0 ? null : 100 * good / (good + failed),
    oldestOpen: open.take(kOldestOpenShown).toList(),
  );
}
