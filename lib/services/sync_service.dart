import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../state/hazard_store.dart';
import 'photo_hash.dart';
import '../l10n/l10n.dart';

/// অ্যাপ-জুড়ে একটি sync সার্ভিস; Firebase চালু না হলে null।
SyncService? syncService;

/// সার্ভারের সাথে কথা বলার অংশ। Firebase ছাড়া অন্য ব্যাকএন্ডে যেতে চাইলে
/// শুধু এটা নতুন করে implement করলেই হবে।
abstract class SyncBackend {
  /// সাইন-ইন করা ব্যবহারকারীর uid (না থাকলে sync হবে না)।
  String? get currentUid;

  /// নতুন রিপোর্ট তৈরি (একই id দিয়ে আবার ডাকলেও সমস্যা নেই)। দৈনিক সীমা পেরোলে
  /// সার্ভার আটকায়।
  Future<void> createReport(HazardReport report);

  /// "আমিও দেখেছি" (প্রতি ব্যবহারকারী একবার; সার্ভারের নিয়মে বাধ্য)।
  Future<void> addWitness(HazardReport report, WitnessRecord witness);

  /// এই hash-এর কাছাকাছি ছবির রিপোর্ট (hash-এর অংশ মিলিয়ে প্রার্থী; পুরো যাচাই কলারের)।
  Future<List<({String id, String hash})>> findPhotosByHash(String hash);

  /// Firestore-এর "fsphoto:" ছবি নামানো (অন্য ধরনের URL হলে null)।
  Future<Uint8List?> downloadPhoto(String url);

  /// আগের রিপোর্টে [count]টি confirmation যোগ; severity সর্বোচ্চটি থাকে।
  Future<void> addConfirmations(HazardReport report, int count);

  /// Officer-এর status পরিবর্তন পাঠানো।
  Future<void> pushStatus(HazardReport report);

  /// ছবি আপলোড করে তার URL ("fsphoto:…") ফেরত দেয়। [kind]: 'report' বা 'repair'।
  Future<String> uploadPhoto(String localPath,
      {required String photoId,
      required String reportId,
      required String kind});

  Future<void> setPhotoUrls(HazardReport report,
      {String? photoUrl, String? afterRepairPhotoUrl, String? reopenPhotoUrl});

  /// Firestore-এর একটি ছবি মুছে ফেলা (আবার ঝাপসা করার পর পুরোনোটি)।
  Future<void> deletePhoto(String url);

  /// রিপোর্টকারীর "সত্যিই ঠিক হয়েছে?" উত্তর (নিশ্চিত, বা আবার খোলা)।
  Future<void> pushVerdict(HazardReport report);

  /// অফলাইনে জমা রিপোর্টের ঠিকানা পরে যোগ করা (একবারই, আগে না থাকলে)।
  Future<void> setAddress(HazardReport report);

  /// এই ব্যবহারকারীর রিপোর্ট সার্ভারে বদলালে সংকেত (Firestore listener; অ্যাপ খোলা থাকলে)।
  Stream<void> watchMyReports(String uid);

  /// [sinceMicros]-এর পরে বদলানো রিপোর্ট (সার্ভারের সময়)।
  Future<({List<HazardReport> reports, int? newestMicros})> pullSince(
      int? sinceMicros);
}

/// অনলাইন হলেই (connectivity_plus) পেন্ডিং রিপোর্ট ও ছবি আপলোড, তারপর
/// সবার রিপোর্ট নামানো। ব্যর্থ হলে exponential backoff-এ আবার চেষ্টা।
/// (lat, lng) → পড়ার মতো ঠিকানা; না পেলে null।
typedef AddressResolver = Future<String?> Function(double lat, double lng);

class SyncService extends ChangeNotifier {
  SyncService(this._store, this._backend, {this.resolveAddress});

  /// অফলাইনে জমা রিপোর্টের ঠিকানা sync-এর সময় পূরণ করতে।
  final AddressResolver? resolveAddress;
  final Set<String> _addressTried = {};

  static const _prefLastPull = 'sync_last_pull_micros';
  static const _prefLastSync = 'sync_last_success';

  final HazardStore _store;
  final SyncBackend _backend;
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _retryTimer;
  Timer? _debounceTimer;
  Timer? _periodicTimer;
  StreamSubscription<void>? _watchSub;
  String? _watchedUid;
  bool _online = false;
  int _failureStreak = 0;
  DateTime? _nextAttemptAt;

  bool isSyncing = false;
  DateTime? lastSyncAt;
  String? lastError;

  bool get isOnline => _online;

  /// সার্ভারে একই/প্রায় একই ছবির অন্য রিপোর্ট থাকলে তার id (না থাকলে null)।
  /// নেটওয়ার্ক না থাকলে exception।
  Future<String?> findDuplicatePhotoOnline(String hash,
      {String? excludeId}) async {
    final candidates =
        await _backend.findPhotosByHash(hash).timeout(kSyncRequestTimeout);
    for (final c in candidates) {
      if (c.id != excludeId &&
          hammingDistance(c.hash, hash) <= kDuplicatePhotoMaxBits) {
        return c.id;
      }
    }
    return null;
  }

  /// Firestore-এ রাখা ছবি নামানো।
  Future<Uint8List?> downloadPhoto(String url) => _backend.downloadPhoto(url);
  int get pendingCount => _store.pendingSync.length;
  int get failedCount =>
      _store.pendingSync.where((r) => r.syncStatus == SyncStatus.failed).length;
  int get syncedCount => _store.all
      .where((r) => r.isUserSubmitted && r.syncStatus == SyncStatus.synced)
      .length;

  Future<void> start() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getString(_prefLastSync);
      if (last != null) lastSyncAt = DateTime.tryParse(last);
    } catch (_) {}

    _online = _isOnline(await _connectivity.checkConnectivity());
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      final wasOnline = _online;
      _online = _isOnline(results);
      notifyListeners();
      if (_online && !wasOnline) {
        // ইন্টারনেট ফিরে এলে সাথে সাথে চেষ্টা (backoff রিসেট)
        _failureStreak = 0;
        _nextAttemptAt = null;
        syncNow();
      }
    });
    // নতুন রিপোর্ট/পরিবর্তন হলে একটু পরে sync
    _store.addListener(_onStoreChanged);
    // অন্যদের পরিবর্তন (officer গ্রহণ/মেরামত) জানতে নিয়মিত sync
    _periodicTimer = Timer.periodic(kSyncPeriodic, (_) {
      if (_online) syncNow();
    });
    if (_online) syncNow();
  }

  static bool _isOnline(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  void _onStoreChanged() {
    notifyListeners();
    if (!_online || isSyncing || pendingCount == 0) return;
    final next = _nextAttemptAt;
    if (next != null && DateTime.now().isBefore(next)) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(kSyncDebounce, syncNow);
  }

  /// এখনই sync (বাটন থেকে বা স্বয়ংক্রিয়ভাবে)। সফল হলে true।
  Future<bool> syncNow() async {
    if (isSyncing) return false;
    final uid = _backend.currentUid;
    if (uid == null) return false;
    _watch(uid);
    _retryTimer?.cancel();
    isSyncing = true;
    lastError = null;
    notifyListeners();

    var ok = true;
    try {
      ok = await _pushAll();
      await _fillMissingAddresses();
      await _pull();
    } catch (e) {
      ok = false;
      lastError = _friendly(e);
      debugPrint("⚠️ Sync failed: $e");
    }

    isSyncing = false;
    if (ok) {
      _failureStreak = 0;
      _nextAttemptAt = null;
      lastSyncAt = DateTime.now();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefLastSync, lastSyncAt!.toIso8601String());
      } catch (_) {}
    } else {
      _scheduleRetry();
    }
    notifyListeners();
    return ok;
  }

  Future<bool> _pushAll() async {
    final uid = _backend.currentUid!;
    var allOk = true;
    for (final report in _store.pendingSync) {
      try {
        await _push(report, uid).timeout(kSyncRequestTimeout);
        deleteOriginalIfUploaded(report);
        _store.markPushResult(report, success: true);
      } catch (e) {
        allOk = false;
        lastError = _friendly(e);
        debugPrint("⚠️ Sync push failed for ${report.id}: $e");
        _store.markPushResult(report, success: false);
      }
    }
    return allOk;
  }

  /// একটি রিপোর্টের বাকি সব পরিবর্তন পাঠানো। প্রতিটি ধাপ সফল হলে তখনই
  /// লোকালে চিহ্নিত হয়, তাই মাঝপথে ব্যর্থ হলে পরের বার বাকিটুকুই পাঠানো হবে।
  Future<void> _push(HazardReport r, String uid) async {
    final isMine = r.reporterId == uid;

    if (!r.uploaded) {
      // অন্য ব্যবহারকারীর না-পাঠানো রিপোর্ট (একই ফোনে আগের লগইন) — rules আটকাবে
      if (!isMine) throw StateError(tr.syncNotMine);
      // অফলাইনে জমা হলে ঠিকানা এখন (আপলোডের আগে) খোঁজা
      if (r.address == null && resolveAddress != null) {
        _addressTried.add(r.id);
        try {
          r.address = await resolveAddress!(r.latitude, r.longitude);
        } catch (_) {}
      }
      // অফলাইনে জমা হলে সার্ভারের ছবিগুলোর সাথে duplicate যাচাই এখন; মিললে
      // আটকানো নয় (ফোনে আগেই জমা হয়ে গেছে), officer-এর জন্য চিহ্ন দেওয়া
      final hash = r.photoHash;
      if (hash != null && r.photoCheck != 'online') {
        try {
          r.duplicatePhotoOf ??=
              await findDuplicatePhotoOnline(hash, excludeId: r.id);
          r.photoCheck = 'online';
        } catch (e) {
          debugPrint("Duplicate-photo check skipped for ${r.id}: $e");
        }
      }
      // তৈরি করার সময় confirmationCount ও status পুরোটাই যায়
      await _backend.createReport(r);
      r
        ..uploaded = true
        ..pendingConfirmations = 0
        ..statusDirty = false;
    }
    if (r.pendingConfirmations > 0) {
      final count = r.pendingConfirmations;
      await _backend.addConfirmations(r, count);
      r.pendingConfirmations -= count;
    }
    if (r.statusDirty) {
      await _backend.pushStatus(r);
      r.statusDirty = false;
    }
    if (r.verdictDirty) {
      try {
        await _backend.pushVerdict(r);
        r.verdictDirty = false;
      } catch (e) {
        // সার্ভার আটকালে (৭ দিন পেরিয়েছে বা আগেই উত্তর দেওয়া) বারবার নয়;
        // পরের pull সার্ভারের অবস্থা ফিরিয়ে আনে
        if (e.toString().contains('permission-denied')) {
          HazardStore.undoVerdict(r);
          throw StateError(
              tr.syncVerdictRefused(r.id, num0(kFixVerdictWindow.inDays)));
        }
        rethrow;
      }
    }
    if (r.reopenPhotoPath != null && !File(r.reopenPhotoPath!).existsSync()) {
      r.reopenPhotoPath = null;
    }
    if (r.needsReopenPhotoUpload) {
      r.reopenPhotoUrl = await _backend.uploadPhoto(r.reopenPhotoPath!,
          photoId: '${r.id}_reopen_${r.reopenCount}',
          reportId: r.id,
          kind: 'reopen');
      await _backend.setPhotoUrls(r, reopenPhotoUrl: r.reopenPhotoUrl);
    }
    final witness = r.pendingWitness;
    if (witness != null) {
      try {
        await _backend.addWitness(r, witness);
        r.pendingWitness = null;
      } catch (e) {
        // সার্ভার আটকালে (যেমন অন্য ফোন থেকে আগেই নিশ্চিত করা, বা রিপোর্ট বন্ধ)
        // বারবার চেষ্টা না করে বাদ; লোকাল গণনাও ফেরত
        if (e.toString().contains('permission-denied')) {
          r
            ..pendingWitness = null
            ..witnessUids.remove(witness.uid);
          throw StateError(tr.syncWitnessRefused(r.id));
        }
        rethrow;
      }
    }
    // ছবির ফাইল মুছে গিয়ে থাকলে আর আপলোডের চেষ্টা নয়
    if (r.photoPath != null && !File(r.photoPath!).existsSync()) {
      r.photoPath = null;
    }
    if (r.afterRepairPhotoPath != null &&
        !File(r.afterRepairPhotoPath!).existsSync()) {
      r.afterRepairPhotoPath = null;
    }
    if (r.needsPhotoUpload) {
      r.photoUrl = await _backend.uploadPhoto(r.photoPath!,
          photoId: r.photoVersion == 0 ? r.id : '${r.id}_v${r.photoVersion}',
          reportId: r.id,
          kind: 'report');
      await _backend.setPhotoUrls(r, photoUrl: r.photoUrl);
    }
    // আবার ঝাপসা করা হলে পুরোনো (কম ঝাপসা) ছবি সার্ভার থেকে মুছে ফেলা
    final previous = r.previousPhotoUrl;
    if (previous != null && r.photoUrl != null) {
      await _backend.deletePhoto(previous);
      r.previousPhotoUrl = null;
    }
    if (r.needsRepairPhotoUpload) {
      r.afterRepairPhotoUrl = await _backend.uploadPhoto(
          r.afterRepairPhotoPath!,
          photoId: '${r.id}_repair_${DateTime.now().millisecondsSinceEpoch}',
          reportId: r.id,
          kind: 'repair');
      await _backend.setPhotoUrls(r,
          afterRepairPhotoUrl: r.afterRepairPhotoUrl);
    }
  }

  /// রিপোর্ট ও তার ঝাপসা ছবি সার্ভারে পৌঁছালে মূল (ঝাপসা না করা) ছবি ফোন থেকে মুছে ফেলা।
  static void deleteOriginalIfUploaded(HazardReport r) {
    final original = r.photoOriginalPath;
    if (original == null || !r.uploaded || r.photoUrl == null) return;
    try {
      final f = File(original);
      if (f.existsSync()) f.deleteSync();
    } catch (e) {
      debugPrint("Couldn't delete original photo: $e");
    }
    r.photoOriginalPath = null;
  }

  /// আপলোড হয়ে গেছে কিন্তু ঠিকানা নেই (তখন geocoder পাওয়া যায়নি) — নিজের রিপোর্টে
  /// সেশনে একবার চেষ্টা।
  Future<void> _fillMissingAddresses() async {
    final uid = _backend.currentUid, resolver = resolveAddress;
    if (uid == null || resolver == null) return;
    for (final r in _store.all.where((r) =>
        r.isUserSubmitted &&
        r.uploaded &&
        r.address == null &&
        r.reporterId == uid &&
        !_addressTried.contains(r.id))) {
      _addressTried.add(r.id);
      try {
        final address = await resolver(r.latitude, r.longitude);
        if (address == null) continue;
        r.address = address;
        await _backend.setAddress(r).timeout(kSyncRequestTimeout);
        _store.markPushResult(r, success: true);
      } catch (e) {
        debugPrint("Address fill failed for ${r.id}: $e");
      }
    }
  }

  Future<void> _pull() async {
    final prefs = await SharedPreferences.getInstance();
    var since = prefs.getInt(_prefLastPull);
    while (true) {
      final page = await _backend.pullSince(since).timeout(kSyncRequestTimeout);
      _store.applyRemote(page.reports);
      if (page.newestMicros == null ||
          page.reports.length < kSyncPullPageSize) {
        if (page.newestMicros != null) {
          await prefs.setInt(_prefLastPull, page.newestMicros!);
        }
        return;
      }
      since = page.newestMicros;
      await prefs.setInt(_prefLastPull, since!);
    }
  }

  /// নিজের রিপোর্ট সার্ভারে বদলালেই sync (প্রথম snapshot বাদ — সেটা বর্তমান অবস্থা)।
  void _watch(String uid) {
    if (_watchedUid == uid) return;
    _watchSub?.cancel();
    _watchedUid = uid;
    _watchSub = _backend.watchMyReports(uid).skip(1).listen((_) {
      if (_online && !isSyncing) syncNow();
    }, onError: (Object e) {
      debugPrint("Report listener stopped: $e");
      _watchedUid = null;
    });
  }

  void _scheduleRetry() {
    _failureStreak++;
    final seconds = min(
      kSyncRetryMax.inSeconds,
      kSyncRetryBase.inSeconds * pow(2, _failureStreak - 1).toInt(),
    );
    final delay = Duration(seconds: seconds);
    _nextAttemptAt = DateTime.now().add(delay);
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (_online) syncNow();
    });
    debugPrint("🔁 Sync retry in ${delay.inSeconds}s");
  }

  /// লগআউট/অন্য অ্যাকাউন্টে গেলে সার্ভার থেকে আবার পুরোটা নামাতে।
  Future<void> resetPullCursor() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefLastPull);
  }

  static String _friendly(Object e) {
    final text = e.toString();
    if (e is TimeoutException) return tr.syncTimeout;
    if (text.contains('permission-denied')) {
      return tr.syncDenied;
    }
    if (text.contains('unavailable') || text.contains('network')) {
      return tr.syncNoConnection;
    }
    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _retryTimer?.cancel();
    _debounceTimer?.cancel();
    _periodicTimer?.cancel();
    _watchSub?.cancel();
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }
}
