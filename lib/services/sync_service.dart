import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/widgets.dart';
import '../config/network_config.dart';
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

class SyncService extends ChangeNotifier with WidgetsBindingObserver {
  SyncService(this._store, this._backend,
      {this.resolveAddress,
      this.clock = DateTime.now,
      this.readLink,
      this.linkChanges,
      this.sessionUid,
      this.sessionChanges,
      this.onSessionChanged,
      this.onPulled});

  final DateTime Function() clock;
  final Future<List<ConnectivityResult>> Function()? readLink;
  final Stream<List<ConnectivityResult>>? linkChanges;
  final String? Function()? sessionUid;
  final Stream<String?>? sessionChanges;
  final VoidCallback? onSessionChanged;
  StreamSubscription<String?>? _sessions;
  bool _appEnabled = AppNetwork.enabled;
  final void Function(String uid)? onPulled;
  String? get _uid {
    final id = _backend.currentUid;
    return sessionUid == null || sessionUid!() == id ? id : null;
  }

  String? _account;
  int _epoch = 0, _linkVersion = 0;
  bool _started = false, _closed = false, _connected = false;
  bool restored = false, unreachable = false;
  Timer? _restoreTimer;
  DateTime? _success;
  DateTime? get lastSyncAt {
    final value = _success;
    if (_account != _uid || value == null || value.isAfter(clock())) {
      return null;
    }
    return value;
  }

  bool _current(int epoch) =>
      !_closed &&
      epoch == _epoch &&
      _account == _uid &&
      (!_started || AppNetwork.enabled);
  void _guard(int epoch) {
    if (!_current(epoch)) throw StateError('Session changed');
  }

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
  String? lastError;

  bool get isOnline => _online && AppNetwork.enabled;

  /// সার্ভারে একই/প্রায় একই ছবির অন্য রিপোর্ট থাকলে তার id (না থাকলে null)।
  /// নেটওয়ার্ক না থাকলে exception।
  Future<String?> findDuplicatePhotoOnline(String hash,
      {String? excludeId}) async {
    if (_started && !isOnline) throw const SocketException("Offline");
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
  Future<Uint8List?> downloadPhoto(String url) async =>
      _started && !isOnline ? null : _backend.downloadPhoto(url);
  bool _inScope(HazardReport r) =>
      _uid != null && (r.uploaded || r.reporterId == _uid);
  int get pendingCount => _store.pendingSync.where(_inScope).length;
  int get failedCount => _store.pendingSync
      .where((r) => _inScope(r) && r.syncStatus == SyncStatus.failed)
      .length;
  int get syncedCount => _store.all
      .where((r) => r.isUserSubmitted && r.uploaded && r.isSynced)
      .length;

  Future<void> start() async {
    if (_started || _closed) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    AppNetwork.setting.addListener(_settingChanged);
    _store.addListener(_onStoreChanged);
    _sessions = sessionChanges?.listen((_) => accountChanged(),
        onError: (Object _) => accountChanged());
    await accountChanged();
    if (_closed) return;
    _connectivitySub = (linkChanges ?? _connectivity.onConnectivityChanged)
        .listen(_link, onError: (Object _) => _link([]));
    _periodicTimer = Timer.periodic(kSyncPeriodic, (_) {
      if (isOnline) syncNow();
    });
    await refreshLink();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshLink();
  }

  Future<void> refreshLink() async {
    final stamp = ++_linkVersion;
    try {
      final info = await (readLink ?? _connectivity.checkConnectivity)();
      if (!_closed && stamp == _linkVersion) _link(info);
    } catch (_) {
      if (!_closed && stamp == _linkVersion) _link([]);
    }
  }

  bool _observed = false;
  void _link(List<ConnectivityResult> values) {
    _linkVersion++;
    _connected = _isOnline(values);
    _settingChanged();
  }

  void _settingChanged() {
    final next = _connected && AppNetwork.enabled;
    if (_closed) return;
    final changed = _appEnabled != AppNetwork.enabled;
    _appEnabled = AppNetwork.enabled;
    if (_observed && _online == next && !changed) return;
    if (!_appEnabled) _invalidate();
    restored = _observed && next;
    _observed = true;
    _online = next;
    _restoreTimer?.cancel();
    if (restored) {
      _restoreTimer = Timer(const Duration(seconds: 8), () {
        restored = false;
        notifyListeners();
      });
    }
    notifyListeners();
    if (next) {
      _failureStreak = 0;
      _nextAttemptAt = null;
      syncNow();
    }
  }

  void _invalidate() {
    _epoch++;
    _retryTimer?.cancel();
    _debounceTimer?.cancel();
    _watchSub?.cancel();
    _watchedUid = null;
    isSyncing = false;
    _failureStreak = 0;
    _nextAttemptAt = null;
  }

  Future<void> accountChanged() async {
    if (_closed) return;
    onSessionChanged?.call();
    if (_account == _uid) return;
    _invalidate();
    _account = _uid;
    _addressTried.clear();
    lastError = null;
    unreachable = false;
    _success = null;
    notifyListeners();
    final id = _account, epoch = _epoch;
    if (id == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString('$_prefLastSync:$id');
      final parsed = DateTime.tryParse(text ?? '');
      if (!_closed &&
          epoch == _epoch &&
          _uid == id &&
          _success == null &&
          parsed != null &&
          parsed.isUtc &&
          parsed.toIso8601String() == text &&
          parsed.year >= 2000 &&
          !parsed.isAfter(clock())) {
        _success = parsed.toLocal();
        notifyListeners();
      }
    } catch (_) {}
    if (_current(epoch) && isOnline) syncNow();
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
    if (_closed || (_started && !isOnline)) return false;
    final uid = _uid;
    if (uid == null || isSyncing) return false;
    if (!_started) _account = uid;
    final epoch = _epoch;
    if (!_current(epoch)) return false;
    _retryTimer?.cancel();
    isSyncing = true;
    lastError = null;
    unreachable = false;
    notifyListeners();

    var ok = true;
    try {
      _watch(uid);
      ok = await _pushAll(uid, epoch);
      _guard(epoch);
      final enriched = await _fillMissingAddresses(epoch);
      _guard(epoch);
      await _pull(epoch);
      _guard(epoch);
      onPulled?.call(uid);
      ok = ok && enriched && pendingCount == 0;
    } catch (e) {
      if (!_current(epoch)) return false;
      ok = false;
      unreachable |= _unreachable(e);
      lastError = _friendly(e);
    }
    if (!_current(epoch)) return false;
    if (ok) {
      _failureStreak = 0;
      _nextAttemptAt = null;
      final success = clock();
      _success = success;
      try {
        final prefs = await SharedPreferences.getInstance();
        if (_current(epoch)) {
          await prefs.setString(
              '$_prefLastSync:$uid', success.toUtc().toIso8601String());
        }
      } catch (_) {}
    } else {
      lastError ??= tr.syncFailedRetry;
      _scheduleRetry();
    }
    if (!_current(epoch)) return false;
    isSyncing = false;
    notifyListeners();
    return ok;
  }

  static bool _unreachable(Object error) =>
      error is TimeoutException ||
      error is SocketException ||
      error.toString().contains('unavailable') ||
      error.toString().contains('network');

  Future<bool> _pushAll(String uid, int epoch) async {
    var allOk = true;
    for (final report in _store.pendingSync.where(_inScope)) {
      _guard(epoch);
      try {
        await _push(report, uid, epoch).timeout(kSyncRequestTimeout);
        _guard(epoch);
        deleteOriginalIfUploaded(report);
        _store.markPushResult(report, success: true);
      } catch (e) {
        _guard(epoch);
        allOk = false;
        unreachable |= _unreachable(e);
        lastError = _friendly(e);
        _store.markPushResult(report, success: false);
      }
    }
    return allOk;
  }

  /// একটি রিপোর্টের বাকি সব পরিবর্তন পাঠানো। প্রতিটি ধাপ সফল হলে তখনই
  /// লোকালে চিহ্নিত হয়, তাই মাঝপথে ব্যর্থ হলে পরের বার বাকিটুকুই পাঠানো হবে।
  Future<void> _push(HazardReport r, String uid, int epoch) async {
    final isMine = r.reporterId == uid;

    if (!r.uploaded) {
      // অন্য ব্যবহারকারীর না-পাঠানো রিপোর্ট (একই ফোনে আগের লগইন) — rules আটকাবে
      if (!isMine) throw StateError(tr.syncNotMine);
      // অফলাইনে জমা হলে ঠিকানা এখন (আপলোডের আগে) খোঁজা
      if (r.address == null && resolveAddress != null) {
        _addressTried.add(r.id);
        try {
          r.address = await resolveAddress!(r.latitude, r.longitude);
          _guard(epoch);
        } catch (_) {
          _guard(epoch);
        }
      }
      // অফলাইনে জমা হলে সার্ভারের ছবিগুলোর সাথে duplicate যাচাই এখন; মিললে
      // আটকানো নয় (ফোনে আগেই জমা হয়ে গেছে), officer-এর জন্য চিহ্ন দেওয়া
      final hash = r.photoHash;
      if (hash != null && r.photoCheck != 'online') {
        try {
          r.duplicatePhotoOf ??=
              await findDuplicatePhotoOnline(hash, excludeId: r.id);
          _guard(epoch);
          r.photoCheck = 'online';
        } catch (e) {
          _guard(epoch);
          debugPrint("Duplicate-photo check unavailable");
        }
      }
      // তৈরি করার সময় confirmationCount ও status পুরোটাই যায়
      await _backend.createReport(r);
      _guard(epoch);
      r
        ..uploaded = true
        ..pendingConfirmations = 0
        ..statusDirty = false;
    }
    if (r.pendingConfirmations > 0) {
      final count = r.pendingConfirmations;
      await _backend.addConfirmations(r, count);
      _guard(epoch);
      r.pendingConfirmations -= count;
    }
    if (r.statusDirty) {
      await _backend.pushStatus(r);
      _guard(epoch);
      r.statusDirty = false;
    }
    if (r.verdictDirty) {
      try {
        await _backend.pushVerdict(r);
        _guard(epoch);
        r.verdictDirty = false;
      } catch (e) {
        _guard(epoch);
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
      _guard(epoch);
      await _backend.setPhotoUrls(r, reopenPhotoUrl: r.reopenPhotoUrl);
      _guard(epoch);
    }
    final witness = r.pendingWitness;
    if (witness != null) {
      try {
        await _backend.addWitness(r, witness);
        _guard(epoch);
        r.pendingWitness = null;
      } catch (e) {
        _guard(epoch);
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
      _guard(epoch);
      await _backend.setPhotoUrls(r, photoUrl: r.photoUrl);
      _guard(epoch);
    }
    // আবার ঝাপসা করা হলে পুরোনো (কম ঝাপসা) ছবি সার্ভার থেকে মুছে ফেলা
    final previous = r.previousPhotoUrl;
    if (previous != null && r.photoUrl != null) {
      await _backend.deletePhoto(previous);
      _guard(epoch);
      r.previousPhotoUrl = null;
    }
    if (r.needsRepairPhotoUpload) {
      r.afterRepairPhotoUrl = await _backend.uploadPhoto(
          r.afterRepairPhotoPath!,
          photoId: '${r.id}_repair_${DateTime.now().millisecondsSinceEpoch}',
          reportId: r.id,
          kind: 'repair');
      _guard(epoch);
      await _backend.setPhotoUrls(r,
          afterRepairPhotoUrl: r.afterRepairPhotoUrl);
      _guard(epoch);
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
      debugPrint("Couldn't delete original photo");
    }
    r.photoOriginalPath = null;
  }

  /// আপলোড হয়ে গেছে কিন্তু ঠিকানা নেই (তখন geocoder পাওয়া যায়নি) — নিজের রিপোর্টে
  /// সেশনে একবার চেষ্টা।
  Future<bool> _fillMissingAddresses(int epoch) async {
    var ok = true;
    final uid = _backend.currentUid, resolver = resolveAddress;
    if (uid == null || resolver == null) return true;
    for (final r in _store.all.where((r) =>
        r.isUserSubmitted &&
        r.uploaded &&
        r.address == null &&
        r.reporterId == uid &&
        !_addressTried.contains(r.id))) {
      _addressTried.add(r.id);
      try {
        _guard(epoch);
        final address = await resolver(r.latitude, r.longitude);
        _guard(epoch);
        if (address == null) continue;
        r.address = address;
        await _backend.setAddress(r).timeout(kSyncRequestTimeout);
        _guard(epoch);
        _store.markPushResult(r, success: true);
      } catch (e) {
        _guard(epoch);
        unreachable |= _unreachable(e);
        ok = false;
      }
    }
    return ok;
  }

  Future<void> _pull(int epoch) async {
    final prefs = await SharedPreferences.getInstance();
    var since = prefs.getInt(_prefLastPull);
    while (true) {
      _guard(epoch);
      final page = await _backend.pullSince(since).timeout(kSyncRequestTimeout);
      _guard(epoch);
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
    final epoch = _epoch;
    _watchSub = _backend.watchMyReports(uid).skip(1).listen((_) {
      if (_current(epoch) && isOnline && !isSyncing) syncNow();
    }, onError: (Object e) {
      if (!_current(epoch)) return;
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
    return tr.syncFailedRetry;
  }

  @override
  void dispose() {
    _closed = true;
    _epoch++;
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
      AppNetwork.setting.removeListener(_settingChanged);
    }
    _restoreTimer?.cancel();
    _sessions?.cancel();
    _connectivitySub?.cancel();
    _retryTimer?.cancel();
    _debounceTimer?.cancel();
    _periodicTimer?.cancel();
    _watchSub?.cancel();
    _store.removeListener(_onStoreChanged);
    super.dispose();
  }
}
