import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_role.dart';
import '../l10n/l10n.dart';
import '../services/backend_connection.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class BackendUser {
  final String uid;
  final String? email;
  final String? displayName;

  /// অ্যাকাউন্ট খোলার সময় (নতুন না পুরোনো ব্যবহারকারী বুঝতে)।
  final DateTime? createdAt;
  const BackendUser(
      {required this.uid, this.email, this.displayName, this.createdAt});
}

/// Officer-এর role ডক (Firestore `officers/{uid}`), শুধু অ্যাডমিন লেখে।
class OfficerProfile {
  final MunicipalityAuthority authority;
  final String name;
  const OfficerProfile({required this.authority, required this.name});
}

/// Auth ব্যাকএন্ড (অ্যাপে Firebase; টেস্টে fake)।
/// ব্যর্থ হলে বোঝার মতো বার্তাসহ [AuthException] ছোড়ে।
abstract class AuthBackend {
  BackendUser? get currentUser;
  Future<BackendUser> signIn(String email, String password);
  Future<BackendUser> signUp(String name, String email, String password);
  Future<void> signOut();

  /// Officer না হলে null। নেটওয়ার্ক না থাকলে [AuthException]।
  Future<OfficerProfile?> fetchOfficerProfile(String uid);
}

/// লগইন স্টেট ও role ধরে রাখে। `currentUser` বদলালে app root নিজে থেকেই
/// Citizen UI বা Municipal Officer Dashboard-এ সুইচ করে।
///
/// Officer role সার্ভারের `officers/{uid}` ডক থেকে আসে এবং এই ডিভাইসে cache হয়,
/// যাতে আগে লগইন করা officer অফলাইনেও অ্যাপ খুলতে পারেন।
class AuthController extends ChangeNotifier {
  AuthBackend? _backend;
  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  static const _rolePrefPrefix = 'role_cache_';

  void attachBackend(AuthBackend backend) => _backend = backend;

  AuthBackend get _auth {
    final b = _backend;
    if (b == null) {
      // কারণ জানা থাকলে সেটাই (ইন্টারনেট নেই / সেটআপ নেই / সার্ভার)
      throw AuthException(backendConnection.problem != null
          ? backendConnection.message
          : tr.authUnavailable);
    }
    return b;
  }

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String _normalize(String email) => email.trim().toLowerCase();

  static String? validateCitizenEmail(String? value) {
    final v = _normalize(value ?? '');
    if (v.isEmpty) return tr.vEnterEmail;
    if (!_emailRegex.hasMatch(v)) return tr.vValidEmail;
    return null;
  }

  static String? validateOfficialEmail(String? value) {
    final v = _normalize(value ?? '');
    if (v.isEmpty) return tr.vOfficialEmail;
    if (!_emailRegex.hasMatch(v)) return tr.vValidEmail;
    // টেস্ট officer (@nogorsheba.test) শুধু debug/profile build-এ; আসল অনুমতি
    // সবসময় সার্ভারের officers/{uid} ডক থেকে আসে।
    final testAccount = !kReleaseMode && v.endsWith("@nogorsheba.test");
    if (!v.endsWith(".gov.bd") && !testAccount) {
      return tr.vGovEmail;
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.length < 6) {
      return tr.vPasswordShort;
    }
    return null;
  }

  /// অ্যাপ চালুর সময়: আগের সেশন (ব্যাকএন্ড নিজেই মনে রাখে) ও cached role।
  Future<void> restoreSession() async {
    final user = _backend?.currentUser;
    if (user == null) return;
    final cached = await _readCachedRole(user.uid);
    if (cached != null) {
      _setUser(_appUser(user, cached.officer));
      return;
    }
    // cache নেই (যেমন পুরোনো ভার্সন থেকে আপডেট): সার্ভার থেকে role
    try {
      final officer = await _auth.fetchOfficerProfile(user.uid);
      await _cacheRole(user.uid, officer);
      _setUser(_appUser(user, officer));
    } catch (e) {
      debugPrint("Couldn't restore role, signing out: $e");
      await _auth.signOut();
    }
  }

  Future<void> loginCitizen(String email, String password) async {
    final user = await _auth.signIn(_normalize(email), password);
    final officer = await _auth.fetchOfficerProfile(user.uid);
    if (officer != null) {
      await _auth.signOut();
      throw AuthException(tr.authUseOfficerTab);
    }
    await _cacheRole(user.uid, null);
    _setUser(_appUser(user, null));
  }

  Future<void> signupCitizen(String name, String email, String password) async {
    final displayName =
        name.trim().isEmpty ? tr.defaultCitizenName : name.trim();
    final user = await _auth.signUp(displayName, _normalize(email), password);
    await _cacheRole(user.uid, null);
    _setUser(_appUser(user, null));
  }

  Future<void> loginOfficer(
    String email,
    String password,
    MunicipalityAuthority authority,
  ) async {
    final user = await _auth.signIn(_normalize(email), password);
    final OfficerProfile? officer;
    try {
      officer = await _auth.fetchOfficerProfile(user.uid);
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
    if (officer == null) {
      await _auth.signOut();
      throw AuthException(tr.authNotOfficer);
    }
    if (officer.authority != authority) {
      await _auth.signOut();
      throw AuthException(tr.authNotAuthorised(authority.shortName));
    }
    await _cacheRole(user.uid, officer);
    _setUser(_appUser(user, officer));
  }

  Future<void> logout() async {
    await _backend?.signOut();
    _setUser(null);
  }

  static AppUser _appUser(BackendUser user, OfficerProfile? officer) =>
      officer == null
          ? AppUser(
              id: user.uid,
              displayName:
                  user.displayName ?? user.email ?? tr.defaultCitizenName,
              role: UserRole.citizen,
              createdAt: user.createdAt,
            )
          : AppUser(
              id: user.uid,
              displayName: officer.name,
              role: UserRole.municipality,
              authority: officer.authority,
              createdAt: user.createdAt,
            );

  // ─────────────── Role cache (SharedPreferences) ───────────────
  // মান: "citizen" অথবা "officer|<authority>|<name>"

  Future<void> _cacheRole(String uid, OfficerProfile? officer) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_rolePrefPrefix$uid',
        officer == null
            ? 'citizen'
            : 'officer|${officer.authority.name}|${officer.name}',
      );
    } catch (e) {
      debugPrint("Role cache write failed: $e");
    }
  }

  Future<({OfficerProfile? officer})?> _readCachedRole(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString('$_rolePrefPrefix$uid');
      if (v == null) return null;
      if (v == 'citizen') return (officer: null);
      final parts = v.split('|');
      final authority = MunicipalityAuthority.values
          .where((a) => a.name == parts[1])
          .firstOrNull;
      if (parts.length < 3 || authority == null) return null;
      return (
        officer: OfficerProfile(
            authority: authority, name: parts.sublist(2).join('|'))
      );
    } catch (e) {
      debugPrint("Role cache read failed: $e");
      return null;
    }
  }

  void _setUser(AppUser? user) {
    _currentUser = user;
    notifyListeners();
  }
}

final AuthController authController = AuthController();
