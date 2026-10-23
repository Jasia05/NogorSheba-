import 'package:flutter/foundation.dart';

import '../models/hazard_model.dart';
import '../models/user_role.dart';
import '../services/report_dedup.dart';
import 'demo_data.dart';
import 'hazard_persistence.dart';
import 'dart:io';

/// সব স্ক্রিনের জন্য একটি shared, observable হ্যাজার্ড স্টোর।
/// Officer status আপডেট করলে citizen-এর রিপোর্ট ও ড্রাইভারদের ম্যাপ একসাথে আপডেট হয়।
class HazardStore extends ChangeNotifier {
  HazardStore([List<HazardReport>? initial]) : _reports = initial ?? [];

  final List<HazardReport> _reports;
  HazardPersistence? _persistence;

  /// অ্যাপ চালুর সময় একবার: ডিস্ক থেকে লোড; এরপর প্রতিটি পরিবর্তন ডিস্কে লেখা হয়।
  Future<void> attachPersistence(HazardPersistence persistence) async {
    final saved = await persistence.loadAll()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _reports
      ..clear()
      ..addAll(saved);
    _persistence = persistence;
    notifyListeners();
  }

  /// স্থায়ী স্টোরেজে আছে কি না (সেভের পর আবার পড়ে যাচাই)। স্টোরেজ না থাকলে false।
  Future<bool> isPersisted(String id) async {
    final p = _persistence;
    if (p == null) return false;
    await _pendingWrite;
    return (await p.loadOne(id)) != null;
  }

  Future<void> _pendingWrite = Future.value();

  void _persist(Iterable<HazardReport> changed) {
    final persistence = _persistence;
    if (persistence == null) return;
    _pendingWrite =
        persistence.saveAll(changed.toList()).catchError((Object e) {
      debugPrint("⚠️ Failed to save reports locally: $e");
    });
  }

  /// Debug: ডেমো রিপোর্ট যোগ (যেগুলোর id আগে থেকে নেই)। কয়টি যোগ হলো তা ফেরত।
  int loadDemoData(List<HazardReport> demo) {
    final existing = _reports.map((r) => r.id).toSet();
    final added = demo.where((r) => !existing.contains(r.id)).toList();
    if (added.isEmpty) return 0;
    _reports
      ..addAll(added)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _persist(added);
    notifyListeners();
    return added.length;
  }

  List<HazardReport> get all => List.unmodifiable(_reports);

  /// ড্রাইভার ম্যাপ ও রুট সেফটির জন্য (HazardReport.isOnMap): Repaired বাদ, নাগরিকের Pending বাদ।
  List<HazardReport> get activeHazards =>
      _reports.where((h) => h.isOnMap).toList();

  /// Officer ড্যাশবোর্ড: শুধু ব্যবহারকারীর জমা দেওয়া রিপোর্ট।
  List<HazardReport> forAuthority(MunicipalityAuthority authority) => _reports
      .where((h) => h.isUserSubmitted && h.authority == authority)
      .toList();

  /// নিজের সব রিপোর্ট — যেকোনো status; অন্যের রিপোর্টে confirmation হিসেবে
  /// merge হওয়াগুলোও।
  List<HazardReport> forReporter(String reporterId) => _reports
      .where((h) =>
          h.isUserSubmitted &&
          (h.reporterId == reporterId || h.confirmedBy.contains(reporterId)))
      .toList();

  /// আগের ভার্সনে ড্যাশক্যাম নিজে থেকে বানানো রিপোর্ট (ব্যবহারকারী Submit করেননি)।
  List<HazardReport> get legacyDashcamReports =>
      _reports.where((h) => !h.isUserSubmitted).toList();

  /// রিপোর্ট স্থায়ীভাবে সরানো (লোকাল; সার্ভারে কিছু পাঠায় না)।
  void removeReports(Iterable<String> ids) {
    final set = ids.toSet();
    _reports.removeWhere((r) => set.contains(r.id));
    _persistence?.deleteAll(set).catchError((Object e) {
      debugPrint("⚠️ Failed to delete reports locally: $e");
    });
    notifyListeners();
  }

  /// নতুন রিপোর্ট যোগ, অথবা কাছাকাছি একই টাইপের active রিপোর্ট থাকলে তাতে merge
  /// (দেখুন report_dedup.dart)। ফলাফলে যে রিপোর্টটি থাকল এবং merge হয়েছে কি না।
  /// [allowMerge] false: অবস্থান আনুমানিক হলে (GPS নেই) সবসময় নতুন রিপোর্ট।
  ({HazardReport report, bool merged}) addOrMerge(HazardReport report,
      {bool allowMerge = true}) {
    final existing = allowMerge ? findDuplicateFor(report) : null;
    if (existing != null) {
      mergeInto(existing, report);
      _persist([existing]);
      notifyListeners();
      return (report: existing, merged: true);
    }
    _reports.insert(0, report);
    _persist([report]);
    notifyListeners();
    return (report: report, merged: false);
  }

  /// সেভের আগে duplicate আছে কি না দেখার জন্য (যেমন ছবি এনকোড এড়াতে)।
  HazardReport? findDuplicateFor(HazardReport report) => findDuplicate(
        _reports,
        type: report.type,
        latitude: report.latitude,
        longitude: report.longitude,
        at: report.lastSeen,
      );

  /// Officer-এর status পরিবর্তন। প্রতিটি পরিবর্তন ইতিহাসে যায় (পাবলিক টাইমলাইন)।
  /// Repaired: ঘটনাস্থলে তোলা প্রমাণের ছবি ও তার GPS ([proof]); মেরামতের সময় = ছবির সময়।
  void updateStatus(
    HazardReport report, {
    required ComplaintStatus status,
    DateTime? estimatedCompletion,
    String? contractorNote,
    RepairProof? proof,
    String? officerId,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    final previous = report.status;
    if (status != previous) {
      report.history = [
        ...report.history,
        StatusEvent(
            switch (status) {
              ComplaintStatus.pending => StatusEvent.sentBack,
              ComplaintStatus.inProgress => StatusEvent.accepted,
              ComplaintStatus.repaired => StatusEvent.repaired,
            },
            status == ComplaintStatus.repaired ? (proof?.photoAt ?? at) : at,
            by: officerId),
      ];
      if (status != ComplaintStatus.pending) report.acceptedAt ??= at;
    }
    // প্রমাণের ছবি বদলালে পুরোনো সার্ভার URL বাদ, নতুনটি আপলোড হবে
    final newProof = status == ComplaintStatus.repaired
        ? (proof?.photoPath ?? report.afterRepairPhotoPath)
        : null;
    if (newProof != report.afterRepairPhotoPath) {
      report.afterRepairPhotoUrl = null;
    }
    report.status = status;
    report.statusDirty = true;
    report.syncStatus = SyncStatus.pending;
    switch (status) {
      case ComplaintStatus.pending:
        report.estimatedCompletion = null;
        report.contractorNote = null;
        report.afterRepairPhotoPath = null;
        report.resolvedAt = null;
      case ComplaintStatus.inProgress:
        report.estimatedCompletion = estimatedCompletion;
        report.contractorNote = contractorNote;
        report.afterRepairPhotoPath = null;
        report.resolvedAt = null;
      case ComplaintStatus.repaired:
        report.afterRepairPhotoPath = newProof;
        if (proof != null) {
          report
            ..repairLatitude = proof.latitude
            ..repairLongitude = proof.longitude
            ..repairAccuracy = proof.accuracy
            ..repairPhotoAt = proof.photoAt
            ..resolvedAt = proof.photoAt;
        }
        report.resolvedAt ??= at;
        if (previous != ComplaintStatus.repaired) {
          // নতুন মেরামত: রিপোর্টকারীর নতুন উত্তর লাগবে
          report
            ..fixVerdict = null
            ..fixVerdictAt = null;
        }
    }
    _persist([report]);
    notifyListeners();
  }

  /// সার্ভার রিপোর্টকারীর উত্তর আটকালে লোকালেও আগের অবস্থায় ফেরা।
  static void undoVerdict(HazardReport r) {
    if (r.fixVerdict == 'reopened') {
      r
        ..status = ComplaintStatus.repaired
        ..reopenCount = r.reopenCount > 0 ? r.reopenCount - 1 : 0
        ..reopenPhotoPath = null;
    }
    final kind = r.fixVerdict == 'reopened'
        ? StatusEvent.reopened
        : StatusEvent.fixConfirmed;
    final last = r.history.lastIndexWhere((e) => e.kind == kind);
    r
      ..history = [
        for (var i = 0; i < r.history.length; i++)
          if (i != last) r.history[i]
      ]
      ..fixVerdict = null
      ..fixVerdictAt = null
      ..verdictDirty = false;
  }

  /// Officer আবার ঝাপসা করা ছবি দিলেন: নতুন সংস্করণ আপলোড হবে, পুরোনোটি সার্ভার থেকে মুছবে।
  void replacePhoto(HazardReport report, String newPath, {int areas = 0}) {
    final old = report.photoPath;
    if (old != null && old != newPath) {
      try {
        File(old).deleteSync();
      } catch (_) {}
    }
    report
      ..previousPhotoUrl = report.photoUrl ?? report.previousPhotoUrl
      ..photoUrl = null
      ..photoPath = newPath
      ..photoVersion = report.photoVersion + 1
      ..areasBlurred = report.areasBlurred + areas
      ..syncStatus = SyncStatus.pending;
    _persist([report]);
    notifyListeners();
  }

  /// রিপোর্টকারী: "হ্যাঁ, ঠিক হয়েছে"।
  void confirmFix(HazardReport report, String uid, {DateTime? now}) {
    final at = now ?? DateTime.now();
    report
      ..fixVerdict = 'confirmed'
      ..fixVerdictAt = at
      ..history = [
        ...report.history,
        StatusEvent(StatusEvent.fixConfirmed, at, by: uid)
      ]
      ..verdictDirty = true
      ..syncStatus = SyncStatus.pending;
    _persist([report]);
    notifyListeners();
  }

  /// রিপোর্টকারী: "না, ঠিক হয়নি" — আবার গৃহীত (In Progress) অবস্থায়, officer-রা
  /// "Reopened" চিহ্ন ও সংখ্যা দেখেন।
  void reopenFix(HazardReport report, String uid,
      {String? comment, String? photoPath, DateTime? now}) {
    final at = now ?? DateTime.now();
    report
      ..fixVerdict = 'reopened'
      ..fixVerdictAt = at
      ..status = ComplaintStatus.inProgress
      // resolvedAt রাখা হয় (সার্ভার আটকালে আগের অবস্থায় ফেরাতে); In Progress-এ ব্যবহৃত হয় না
      ..reopenCount = report.reopenCount + 1
      ..reopenedAt = at
      ..reopenComment = comment
      ..reopenPhotoPath = photoPath
      ..reopenPhotoUrl = null
      ..history = [
        ...report.history,
        StatusEvent(StatusEvent.reopened, at, by: uid)
      ]
      ..verdictDirty = true
      ..syncStatus = SyncStatus.pending;
    _persist([report]);
    notifyListeners();
  }

  /// "আমিও দেখেছি": লোকালে সাথে সাথে গণনা (অফলাইনেও), পরে sync সার্ভারে পাঠায়।
  /// একই ব্যবহারকারী দ্বিতীয়বার চাপলে কিছু হয় না (false)।
  bool addWitness(HazardReport report, WitnessRecord record) {
    if (report.witnessUids.contains(record.uid)) return false;
    report
      ..witnessUids.add(record.uid)
      ..pendingWitness = record
      ..syncStatus = SyncStatus.pending;
    _persist([report]);
    notifyListeners();
    return true;
  }

  /// Officer-এর টাইপ/severity সংশোধন। AI-র মূল ফলাফল (aiClass, aiSeverity) অপরিবর্তিত থাকে,
  /// তাই পরে রিট্রেনিংয়ে "AI কী বলেছিল বনাম officer কী ঠিক করলেন" পাওয়া যায়।
  void correctClassification(
    HazardReport report, {
    required HazardType type,
    required int severity,
    required String? officerId,
  }) {
    if (type == report.type && severity == report.severity) return;
    report
      ..type = type
      ..severity = severity
      ..correctedType = type
      ..correctedSeverity = severity
      ..correctedBy = officerId
      ..correctedAt = DateTime.now()
      ..statusDirty = true
      ..syncStatus = SyncStatus.pending;
    _persist([report]);
    notifyListeners();
  }

  // ─────────────── Sync (SyncService ব্যবহার করে) ───────────────

  /// যেগুলোর কিছু সার্ভারে পাঠানো বাকি (ডেমো রিপোর্ট বাদ)।
  List<HazardReport> get pendingSync => _reports
      .where(
          (r) => r.hasPendingChanges && r.isUserSubmitted && !isDemoReport(r))
      .toList();

  /// একটি রিপোর্টের push সফল/আংশিক হওয়ার পর অবস্থা হালনাগাদ।
  void markPushResult(HazardReport report, {required bool success}) {
    report.syncStatus = success && !report.hasPendingChanges
        ? SyncStatus.synced
        : (success ? SyncStatus.pending : SyncStatus.failed);
    _persist([report]);
    notifyListeners();
  }

  /// সার্ভার থেকে আনা রিপোর্ট লোকাল স্টোরে মেলানো:
  /// - একই id লোকালে আছে: সার্ভারের মান নেওয়া, তবে এই ডিভাইসের না-পাঠানো
  ///   পরিবর্তন (confirmation, status, ছবি) রেখে।
  /// - নতুন id, কিন্তু কাছেই এই ডিভাইসের এখনও-আপলোড-না-হওয়া একই হ্যাজার্ড আছে:
  ///   লোকালটি সার্ভারের রিপোর্টে confirmation হিসেবে মিশে যায় (একই duplicate নিয়ম)।
  /// - না হলে নতুন রিপোর্ট হিসেবে যোগ।
  /// সার্ভার থেকে আসা পরিবর্তন (নোটিফিকেশনের জন্য; main.dart যুক্ত করে)।
  void Function(List<RemoteChange> changes)? onRemoteChanges;

  void applyRemote(List<HazardReport> remote) {
    if (remote.isEmpty) return;
    final changed = <HazardReport>[];
    final notices = <RemoteChange>[];
    for (final incoming in remote) {
      // ড্যাশক্যামের নিজে থেকে বানানো পুরোনো রিপোর্ট সার্ভার থেকে আনা হয় না
      if (!incoming.isUserSubmitted) continue;
      final index = _reports.indexWhere((r) => r.id == incoming.id);
      if (index >= 0) {
        final before = _reports[index];
        final previousStatus = before.status,
            previousWitnesses = before.witnessCount;
        final merged = _mergeRemoteIntoLocal(before, incoming);
        if (merged.status != previousStatus ||
            merged.witnessCount != previousWitnesses) {
          notices.add(RemoteChange(merged, previousStatus, previousWitnesses));
        }
        _reports[index] = merged;
        changed.add(merged);
        continue;
      }
      final localOnly = findDuplicate(
        _reports.where((r) => !r.uploaded && !isDemoReport(r)),
        type: incoming.type,
        latitude: incoming.latitude,
        longitude: incoming.longitude,
        at: incoming.lastSeen,
      );
      if (localOnly != null) {
        _reports.remove(localOnly);
        mergeInto(incoming, localOnly);
        incoming.photoPath ??= localOnly.photoPath;
        incoming.syncStatus = SyncStatus.pending;
      }
      _reports.add(incoming);
      changed.add(incoming);
    }
    _reports.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    _persist(changed);
    notifyListeners();
    if (notices.isNotEmpty) onRemoteChanges?.call(notices);
  }

  static HazardReport _mergeRemoteIntoLocal(
      HazardReport local, HazardReport remote) {
    remote
      ..photoPath = local.photoPath
      ..afterRepairPhotoPath = local.afterRepairPhotoPath
      ..pendingConfirmations = local.pendingConfirmations
      ..confirmedBy = local.confirmedBy
      ..pendingWitness = local.pendingWitness
      ..history = mergeHistory(remote.history, local.history)
      ..reopenPhotoPath = local.reopenPhotoPath
      ..photoCheck ??= local.photoCheck
      ..confirmationCount =
          remote.confirmationCount + local.pendingConfirmations;
    if (local.pendingConfirmations > 0) {
      remote.severity =
          remote.severity > local.severity ? remote.severity : local.severity;
    }
    if (local.statusDirty) {
      remote
        ..status = local.status
        ..estimatedCompletion = local.estimatedCompletion
        ..contractorNote = local.contractorNote
        ..resolvedAt = local.resolvedAt
        ..afterRepairPhotoUrl = local.afterRepairPhotoUrl
        ..acceptedAt = local.acceptedAt ?? remote.acceptedAt
        ..repairLatitude = local.repairLatitude
        ..repairLongitude = local.repairLongitude
        ..repairAccuracy = local.repairAccuracy
        ..repairPhotoAt = local.repairPhotoAt
        ..fixVerdict = local.fixVerdict
        ..fixVerdictAt = local.fixVerdictAt
        ..statusDirty = true;
    }
    // এই ডিভাইসে officer-এর নতুন সংশোধন এখনও সার্ভারে যায়নি
    final lc = local.correctedAt, rc = remote.correctedAt;
    if (local.statusDirty && lc != null && (rc == null || lc.isAfter(rc))) {
      remote
        ..type = local.type
        ..severity = local.severity
        ..correctedType = local.correctedType
        ..correctedSeverity = local.correctedSeverity
        ..correctedBy = local.correctedBy
        ..correctedAt = lc;
    }
    // সার্ভারে এখনও না-পৌঁছানো নিজের "আমিও দেখেছি" রাখা
    final mine = local.pendingWitness?.uid;
    if (mine != null && !remote.witnessUids.contains(mine)) {
      remote.witnessUids = [...remote.witnessUids, mine];
    }
    // রিপোর্টকারীর উত্তর এখনও সার্ভারে যায়নি
    if (local.verdictDirty) {
      remote
        ..fixVerdict = local.fixVerdict
        ..fixVerdictAt = local.fixVerdictAt
        ..status = local.status
        ..resolvedAt = local.resolvedAt
        ..reopenCount = local.reopenCount
        ..reopenedAt = local.reopenedAt
        ..reopenComment = local.reopenComment
        ..verdictDirty = true;
    }
    remote.address ??= local.address;
    remote.syncStatus =
        remote.hasPendingChanges ? local.syncStatus : SyncStatus.synced;
    return remote;
  }
}

/// সার্ভার থেকে আসা একটি রিপোর্টের status/নিশ্চিতকরণ পরিবর্তন (আগের মানসহ)।
class RemoteChange {
  final HazardReport report;
  final ComplaintStatus previousStatus;
  final int previousWitnessCount;
  const RemoteChange(
      this.report, this.previousStatus, this.previousWitnessCount);
}

/// মেরামতের প্রমাণ: ঘটনাস্থলে তোলা ছবি, তোলার সময় ও GPS।
class RepairProof {
  final String photoPath;
  final DateTime photoAt;
  final double latitude, longitude, accuracy;
  const RepairProof({
    required this.photoPath,
    required this.photoAt,
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });
}

/// অ্যাপ-জুড়ে একটি স্টোর; main() চালুর সময় Hive persistence যুক্ত করে।
final HazardStore hazardStore = HazardStore();
