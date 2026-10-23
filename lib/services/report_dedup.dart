import 'dart:math';

import 'package:latlong2/latlong.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';

const _distance = Distance();

/// নতুন রিপোর্টের duplicate: একই টাইপ, এখনও active (Repaired নয়),
/// kDuplicateRadiusMeters-এর মধ্যে, এবং শেষ দেখা kDuplicateWindow-এর মধ্যে।
/// একাধিক থাকলে সবচেয়ে কাছেরটি।
HazardReport? findDuplicate(
  Iterable<HazardReport> existing, {
  required HazardType type,
  required double latitude,
  required double longitude,
  required DateTime at,
}) {
  // manual review (টাইপ অজানা) রিপোর্ট কখনো merge হয় না
  if (type == HazardType.unknown) return null;
  final point = LatLng(latitude, longitude);
  HazardReport? best;
  var bestMeters = double.infinity;
  for (final r in existing) {
    if (r.type != type || !r.isActiveHazard) continue;
    if (at.difference(r.lastSeen).abs() > kDuplicateWindow) continue;
    final meters =
        _distance.as(LengthUnit.Meter, point, LatLng(r.latitude, r.longitude));
    if (meters <= kDuplicateRadiusMeters && meters < bestMeters) {
      best = r;
      bestMeters = meters;
    }
  }
  return best;
}

/// নতুন রিপোর্টকে আগের রিপোর্টে merge: confirmation যোগ হয়, সর্বোচ্চ severity থাকে,
/// lastSeen হালনাগাদ, ছবি না থাকলে নতুনটির ছবি নেয়। আবার sync করতে হবে।
void mergeInto(HazardReport existing, HazardReport incoming) {
  existing.confirmationCount += incoming.confirmationCount;
  // সার্ভারে আগে থেকেই থাকলে পরের sync-এ increment হিসেবে পাঠাতে হবে
  if (existing.uploaded) {
    existing.pendingConfirmations += incoming.confirmationCount;
  }
  existing.severity = max(existing.severity, incoming.severity);
  if (incoming.lastSeen.isAfter(existing.lastSeen)) {
    existing.lastSeen = incoming.lastSeen;
  }
  existing.photoPath ??= incoming.photoPath;
  final by = incoming.reporterId;
  if (by != null &&
      by != existing.reporterId &&
      !existing.confirmedBy.contains(by)) {
    existing.confirmedBy.add(by);
  }
  existing.syncStatus = SyncStatus.pending;
}
