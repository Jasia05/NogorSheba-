import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_role.dart';
import 'app_settings.dart';
import 'auth_controller.dart';

/// এর আগে খোলা অ্যাকাউন্ট "পুরোনো": আগেই পরিচিতি দেখেছেন, আবার দেখানো হয় না।
/// ব্যবহারকারী-ভিত্তিক প্রোফাইল এই সংস্করণে এসেছে (২২ অক্টোবর ২০২৬, ঢাকায় ২৩ অক্টোবর
/// রাত ১২টা); তখনকার সব অ্যাকাউন্ট এর আগে খোলা।
final DateTime kProfileRollout = DateTime.utc(2026, 10, 22, 18);

/// ব্যবহারকারীর প্রোফাইল (Firestore `users/{uid}` + ফোনে কপি): ভাষা ও পরিচিতি শেষ কি না।
class UserProfile {
  final LanguageMode language;
  final bool onboardingCompleted;
  final DateTime? consentAt;
  const UserProfile(
      {required this.language,
      required this.onboardingCompleted,
      this.consentAt});

  UserProfile copyWith(
          {LanguageMode? language,
          bool? onboardingCompleted,
          DateTime? consentAt}) =>
      UserProfile(
        language: language ?? this.language,
        onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
        consentAt: consentAt ?? this.consentAt,
      );

  Map<String, dynamic> toJson() => {
        'language': language.name,
        'onboardingCompleted': onboardingCompleted,
        'consentAt': consentAt?.toIso8601String(),
      };

  factory UserProfile.fromJson(Map j) => UserProfile(
        language: LanguageMode.values
                .where((m) => m.name == j['language'])
                .firstOrNull ??
            LanguageMode.system,
        onboardingCompleted: j['onboardingCompleted'] as bool? ?? false,
        consentAt: DateTime.tryParse('${j['consentAt'] ?? ''}'),
      );
}

/// সার্ভারের দিক (Firebase; টেস্টে নকল)।
abstract class ProfileBackend {
  Future<UserProfile?> fetch(String uid);
  Future<void> save(String uid, UserProfile profile);
}

/// সার্ভার না থাকলে (টেস্ট/অফলাইন শুরু) — কিছুই রাখে না।
class _NoProfileBackend implements ProfileBackend {
  @override
  Future<UserProfile?> fetch(String uid) async => null;
  @override
  Future<void> save(String uid, UserProfile profile) async {}
}

/// লগইনের পর কোন স্ক্রিন: প্রোফাইল লোড হচ্ছে, ভাষা বাছাই, পরিচিতি, বা হোম।
enum ProfileStage { loading, chooseLanguage, onboarding, ready }

/// প্রতিটি ব্যবহারকারীর জন্য আলাদা: নতুন অ্যাকাউন্ট → ভাষা → পরিচিতি → হোম।
/// একই ব্যবহারকারী অন্য ফোনে/আবার ইনস্টল করলে সার্ভারের প্রোফাইল থেকে ভাষা নেয়, আর দেখায় না।
class ProfileController extends ChangeNotifier {
  ProfileController() {
    authController.addListener(_onAuthChanged);
    appSettings.addListener(_onSettingsChanged);
    // আগে থেকেই লগইন থাকলে (সেশন ফেরত) সেটিও ধরা
    scheduleMicrotask(_onAuthChanged);
  }

  ProfileBackend backend = _NoProfileBackend();

  /// সার্ভারের উত্তরের সর্বোচ্চ অপেক্ষা (অফলাইনে আটকে না থাকতে)।
  Duration fetchTimeout = const Duration(seconds: 8);

  String? _uid;
  UserProfile? _profile;
  ProfileStage stage = ProfileStage.loading;

  UserProfile? get profile => _profile;

  /// যার প্রোফাইল বর্তমানে লোড/দেখানো হচ্ছে।
  String? get uid => _uid;

  static String _key(String uid) => 'user_profile_$uid';

  void _onAuthChanged() {
    final user = authController.currentUser;
    if (user?.id == _uid) return;
    _uid = user?.id;
    _profile = null;
    if (user == null) {
      stage = ProfileStage.loading;
      notifyListeners();
      return;
    }
    stage = ProfileStage.loading;
    notifyListeners();
    unawaited(_load(user));
  }

  /// সেটিংস/টগল থেকে ভাষা বদলালে প্রোফাইলেও (এই ফোনে ও সার্ভারে)।
  void _onSettingsChanged() {
    final p = _profile, uid = _uid;
    if (p == null || uid == null || p.language == appSettings.language) return;
    unawaited(_save(uid, p.copyWith(language: appSettings.language)));
  }

  Future<void> _load(AppUser user) async {
    final uid = user.id;
    // ১. এই ফোনে আগে থেকে (অফলাইনেও)
    final local = await _readLocal(uid);
    if (uid != _uid) return;
    if (local != null && local.onboardingCompleted) {
      _apply(local);
      _profile = local;
      _setStage(ProfileStage.ready);
      unawaited(_refreshFromServer(uid));
      return;
    }
    // ২. সার্ভারে (অন্য ফোনে আগে শেষ করেছেন?)
    UserProfile? remote;
    try {
      remote = await backend.fetch(uid).timeout(fetchTimeout);
    } catch (e) {
      debugPrint("Profile fetch failed: $e");
    }
    if (uid != _uid) return;
    if (remote != null && remote.onboardingCompleted) {
      _apply(remote);
      _profile = remote;
      await _writeLocal(uid, remote);
      _setStage(ProfileStage.ready);
      return;
    }
    // ৩. প্রোফাইল নেই: এই সংস্করণের আগের অ্যাকাউন্ট → আগেই দেখেছেন, বর্তমান ভাষা রেখে দেওয়া
    final created = user.createdAt;
    if (remote == null &&
        local == null &&
        (created == null || created.isBefore(kProfileRollout))) {
      final existing = UserProfile(
          language: appSettings.language, onboardingCompleted: true);
      _profile = existing;
      await _save(uid, existing);
      _setStage(ProfileStage.ready);
      return;
    }
    // ৪. নতুন ব্যবহারকারী (বা মাঝপথে থেমেছিলেন): ভাষা বাছাই দিয়ে শুরু
    _profile = remote ?? local;
    _setStage(ProfileStage.chooseLanguage);
  }

  Future<void> _refreshFromServer(String uid) async {
    try {
      final remote = await backend.fetch(uid).timeout(fetchTimeout);
      if (remote == null || uid != _uid) {
        // সার্ভারে নেই (যেমন অফলাইনে শুরু) — এই ফোনের কপি পাঠানো
        if (remote == null && _profile != null && uid == _uid) {
          await backend.save(uid, _profile!);
        }
        return;
      }
      if (remote.language != _profile?.language) {
        _apply(remote);
        _profile = remote;
        await _writeLocal(uid, remote);
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Profile refresh failed: $e");
    }
  }

  /// ভাষা বাছাইয়ের পাতায় যেটি আগে থেকে চিহ্নিত: লগইন স্ক্রিনে টগল করা থাকলে সেটি।
  LanguageMode get suggestedLanguage => appSettings.language == LanguageMode.system
      ? (appSettings.isBangla ? LanguageMode.bangla : LanguageMode.english)
      : appSettings.language;

  /// ভাষা বাছাই: সাথে সাথে পুরো অ্যাপে (লেখা, ভয়েস, নোটিফিকেশন, বাংলা অঙ্ক) ও সংরক্ষণ।
  Future<void> chooseLanguage(LanguageMode language) async {
    final uid = _uid;
    if (uid == null) return;
    if (language == LanguageMode.bangla) await appSettings.setBanglaDigits(true);
    final p = (_profile ??
            const UserProfile(
                language: LanguageMode.system, onboardingCompleted: false))
        .copyWith(language: language);
    _profile = p;
    await appSettings.setLanguage(language);
    _setStage(ProfileStage.onboarding);
    await _save(uid, p);
  }

  /// "ভাষা বদলান" (পরিচিতির প্রথম পাতা থেকে)।
  void backToLanguage() => _setStage(ProfileStage.chooseLanguage);

  /// পরিচিতি শেষ (সম্মতিসহ) → হোম।
  Future<void> completeOnboarding() async {
    final uid = _uid;
    if (uid == null) return;
    final p = (_profile ??
            UserProfile(
                language: appSettings.language, onboardingCompleted: false))
        .copyWith(onboardingCompleted: true, consentAt: DateTime.now());
    _profile = p;
    _setStage(ProfileStage.ready);
    await _save(uid, p);
  }

  void _apply(UserProfile p) {
    if (appSettings.language != p.language) appSettings.setLanguage(p.language);
  }

  void _setStage(ProfileStage s) {
    stage = s;
    notifyListeners();
  }

  Future<void> _save(String uid, UserProfile p) async {
    await _writeLocal(uid, p);
    try {
      await backend.save(uid, p).timeout(fetchTimeout);
    } catch (e) {
      // অফলাইন: ফোনে আছে, পরে লগইনে/রিফ্রেশে পাঠানো হবে
      debugPrint("Profile save to server failed: $e");
    }
  }

  static Future<UserProfile?> _readLocal(String uid) async {
    try {
      final s = (await SharedPreferences.getInstance()).getString(_key(uid));
      return s == null ? null : UserProfile.fromJson(jsonDecode(s) as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeLocal(String uid, UserProfile p) async {
    try {
      await (await SharedPreferences.getInstance())
          .setString(_key(uid), jsonEncode(p.toJson()));
    } catch (e) {
      debugPrint("Profile local save failed: $e");
    }
  }

  /// টেস্টের জন্য: নতুন করে শুরু।
  @visibleForTesting
  void resetForTest() {
    _uid = null;
    _profile = null;
    stage = ProfileStage.loading;
    backend = _NoProfileBackend();
  }
}

final ProfileController profileController = ProfileController();
