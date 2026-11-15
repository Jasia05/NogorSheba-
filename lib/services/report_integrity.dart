import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import 'photo_hash.dart';
import '../l10n/l10n.dart';

// ভুয়া রিপোর্ট ঠেকানোর নিয়ম (UI ছাড়া, তাই টেস্ট করা সহজ)।
// সার্ভারের দিকেও একই নিয়ম firestore.rules-এ যতটা সম্ভব বাধ্য।

const Distance _distance = Distance();

double metersBetween(double lat1, double lng1, double lat2, double lng2) =>
    _distance.as(LengthUnit.Meter, LatLng(lat1, lng1), LatLng(lat2, lng2));

/// ছবি পুরোনো হলে কারণ, নইলে null।
String? photoAgeProblem(DateTime? capturedAt, DateTime now) {
  if (capturedAt == null) return tr.integrityTakeOnSite;
  final age = now.difference(capturedAt);
  if (age > kReportMaxPhotoAge) {
    return tr.integrityPhotoOld(
        num0(age.inMinutes), num0(kReportMaxPhotoAge.inMinutes));
  }
  if (age.isNegative && age.abs() > const Duration(minutes: 2)) {
    return tr.integrityPhotoFuture;
  }
  return null;
}

/// GPS যথেষ্ট নির্ভুল না হলে কারণ, নইলে null।
String? gpsAccuracyProblem(double? accuracy) {
  if (accuracy == null) return tr.gpsUnknown;
  if (accuracy > kReportMaxGpsAccuracyMeters) {
    return tr.gpsTooWeak(
        num0(accuracy.round()), num0(kReportMaxGpsAccuracyMeters.round()));
  }
  return null;
}

/// একই বা প্রায় একই ছবি দিয়ে আগে রিপোর্ট হয়েছে কি না (সবচেয়ে কাছেরটি)।
HazardReport? findDuplicatePhoto(Iterable<HazardReport> reports, String hash,
    {String? excludeId}) {
  HazardReport? best;
  var bestBits = kDuplicatePhotoMaxBits + 1;
  for (final r in reports) {
    final h = r.photoHash;
    if (h == null || r.id == excludeId) continue;
    final bits = hammingDistance(h, hash);
    if (bits < bestBits) {
      best = r;
      bestBits = bits;
    }
  }
  return best;
}

String duplicatePhotoMessage(HazardReport existing) =>
    tr.duplicatePhoto(existing.id);

/// জমার সময় [now]-এর আগের ২৪ ঘণ্টার মধ্যে কি না।
bool isWithinRollingDay(DateTime submittedAt, DateTime now) {
  final age = now.difference(submittedAt);
  return !age.isNegative && age < const Duration(hours: 24);
}

/// শেষ ২৪ ঘণ্টায় কয়টি জমা হয়েছে।
int submissionsInLastDay(Iterable<DateTime> submissions, DateTime now) =>
    submissions.where((t) => isWithinRollingDay(t, now)).length;

String? dailyLimitProblem(Iterable<DateTime> submissions, DateTime now) {
  final n = submissionsInLastDay(submissions, now);
  if (n < kMaxReportsPerDay) return null;
  return tr.dailyLimit(num0(kMaxReportsPerDay));
}

/// "আমিও দেখেছি" চাপা যাবে কি না। null = যাবে; নইলে কারণ।
/// [userLat]/[userLng] null মানে এখনও GPS নেই।
String? seeItTooProblem(
  HazardReport r, {
  required String? uid,
  required double? userLat,
  required double? userLng,
  required double? accuracy,
}) {
  if (uid == null) return tr.seeLoginFirst;
  if (!r.isUserSubmitted || r.status == ComplaintStatus.repaired) {
    return tr.seeOnlyOpen;
  }
  if (r.reporterId == uid || r.confirmedBy.contains(uid)) {
    return tr.seeOwnReport;
  }
  if (r.witnessUids.contains(uid)) return tr.seeAlreadyConfirmed;
  if (userLat == null || userLng == null) return tr.waitingForGps;
  final gps = gpsAccuracyProblem(accuracy);
  if (gps != null) return gps;
  final d = metersBetween(userLat, userLng, r.latitude, r.longitude);
  if (d > kSeeItTooRadiusMeters) {
    return tr.seeTooFar(num0(d.round()), num0(kSeeItTooRadiusMeters.round()));
  }
  return null;
}

/// Officer-এর তালিকা সাজানোর অগ্রাধিকার স্কোর (বড় = আগে)।
/// severity (০–৫) সবচেয়ে বেশি ওজন; তারপর কতজন নিশ্চিত করেছেন (সর্বোচ্চ ১০ জন ধরা)
/// ও কতদিন ধরে খোলা (সর্বোচ্চ ৩০ দিন)।
double priorityScore(HazardReport r, {DateTime? now}) {
  final people = (r.confirmationCount - 1) + r.witnessCount;
  final days = (now ?? DateTime.now()).difference(r.timestamp).inHours / 24;
  return r.severity * 20.0 + min(people, 10) * 5.0 + min(max(days, 0), 30);
}
