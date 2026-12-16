import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/hazard_model.dart';
import '../state/app_settings.dart';
import '../state/hazard_store.dart';
import '../state/recent_detections_store.dart';
import 'photo_storage.dart';

/// "আমার অ্যাকাউন্ট ও তথ্য মুছুন"-এর পরিকল্পনা (UI ছাড়া, টেস্টযোগ্য)।
class DeletionPlan {
  /// সার্ভার থেকে পুরো মুছবে: অপেক্ষমাণ, আর কেউ নিশ্চিত করেননি।
  final List<HazardReport> delete;

  /// নাম ও লেখা বাদ দিয়ে রাখা হবে: কর্তৃপক্ষ গ্রহণ করেছে বা অন্যরা নিশ্চিত করেছেন —
  /// এটা এখন হ্যাজার্ডের পাবলিক রেকর্ড।
  final List<HazardReport> anonymize;

  /// অন্যের রিপোর্টে আমার "আমিও দেখেছি" (আমার GPS-সহ) — মুছবে।
  final List<HazardReport> unwitness;

  const DeletionPlan(this.delete, this.anonymize, this.unwitness);
}

DeletionPlan planAccountDeletion(Iterable<HazardReport> reports, String uid) {
  final delete = <HazardReport>[], anonymize = <HazardReport>[];
  final unwitness = <HazardReport>[];
  for (final r in reports.where((r) => r.isUserSubmitted && r.uploaded)) {
    if (r.reporterId == uid) {
      final sharedRecord = r.status != ComplaintStatus.pending ||
          r.witnessCount > 0 ||
          r.confirmationCount > 1;
      (sharedRecord ? anonymize : delete).add(r);
    } else if (r.witnessUids.contains(uid)) {
      unwitness.add(r);
    }
  }
  return DeletionPlan(delete, anonymize, unwitness);
}

/// সার্ভারের দিক (Firebase; টেস্টে নকল)।
abstract class PrivacyBackend {
  /// পাসওয়ার্ড যাচাই (কিছু মোছার আগেই)। ভুল হলে exception।
  Future<void> reauthenticate(String password);
  Future<void> deleteReport(HazardReport report);
  Future<void> anonymizeReport(HazardReport report);
  Future<void> removeWitness(HazardReport report, String uid);
  Future<void> deleteUserStats(String uid);
  Future<void> deleteAuthUser();
}

class DeletionSessionChanged implements Exception {}

/// সব মুছে ফেলা: আগে পাসওয়ার্ড যাচাই, তারপর সার্ভারের তথ্য, অ্যাকাউন্ট, শেষে এই ফোনের সব।
/// সার্ভারের কোনো ধাপ ব্যর্থ হলে থেমে যায় (অ্যাকাউন্ট থাকে, আবার চেষ্টা করা যায়)।
Future<DeletionPlan> deleteAccountAndData({
  required PrivacyBackend backend,
  required HazardStore store,
  required String uid,
  required String password,
  RecentDetectionsStore? recent,
  bool wipePhoneFiles = true,
  bool Function()? sameOwner,
  Future<void> Function(String uid)? afterAuthDeletion,
}) async {
  // Never apply a pending deletion to a replacement session.
  void checkSession() {
    if (sameOwner != null && !sameOwner()) throw DeletionSessionChanged();
  }

  checkSession();
  await backend.reauthenticate(password);
  final plan = planAccountDeletion(store.all, uid);
  for (final r in plan.delete) {
    checkSession();
    await backend.deleteReport(r);
  }
  for (final r in plan.anonymize) {
    checkSession();
    await backend.anonymizeReport(r);
  }
  for (final r in plan.unwitness) {
    checkSession();
    await backend.removeWitness(r, uid);
  }
  checkSession();
  await backend.deleteUserStats(uid);
  checkSession();
  await backend.deleteAuthUser();
  await afterAuthDeletion?.call(uid);

  // এই ফোনের সব কিছু
  store.removeReports(store.all.map((r) => r.id).toList());
  await recent?.clearAll();
  if (wipePhoneFiles) {
    try {
      final dir = await hazardPhotoDirectory();
      if (dir.existsSync()) await dir.delete(recursive: true);
    } on FileSystemException catch (e) {
      debugPrint("Photo folder delete failed: $e");
    }
    await appSettings.resetForDeletedAccount();
  }
  return plan;
}
