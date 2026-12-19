import 'dart:async';
import 'package:flutter_application_1/features/profile/models/personal_profile.dart';
import 'package:flutter_application_1/features/profile/services/account_security.dart';
import 'package:flutter_application_1/features/profile/services/profile_store.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'package:image_picker/image_picker.dart';

class Session extends AuthController {
  AppUser? user;
  Session([String? id = 'a']) {
    use(id);
  }
  void use(String? uid, {bool officer = false}) {
    user = uid == null
        ? null
        : AppUser(
            id: uid,
            displayName: officer ? 'Official' : 'Initial',
            role: officer ? UserRole.municipality : UserRole.citizen,
            authority: officer ? MunicipalityAuthority.dncc : null);
    notifyListeners();
  }

  @override
  AppUser? get currentUser => user;
}

class FakeSecurity implements AccountSecurityBackend {
  final events = StreamController<String?>.broadcast(sync: true);
  final calls = <String>[];
  @override
  AccountIdentity? current = AccountIdentity('a',
      email: 'a@example.test', joined: DateTime(2022, 3, 12));
  void switchTo(String? uid) {
    current =
        uid == null ? null : AccountIdentity(uid, email: '$uid@example.test');
    events.add(uid);
  }

  @override
  Stream<String?> get sessions => events.stream;
  Completer<void>? pause;
  AccountIssue? error;
  Future<void> _call(String name) async {
    calls.add(name);
    if (pause != null) await pause!.future;
    if (error != null) throw error!;
  }

  @override
  Future<void> reset(String email) => _call('reset $email');
  @override
  Future<void> reauthenticate(String uid, String currentPassword) =>
      _call('reauth $uid');
  @override
  Future<void> update(String uid, String newPassword) => _call('update $uid');
  @override
  Future<void> sendVerification(String uid) => _call('send $uid');
  @override
  Future<void> refresh(String uid) async {
    await _call('refresh $uid');
    current = AccountIdentity(uid, email: current?.email, verified: true);
    events.add(uid);
  }
}

ProfileSnapshot snapshot(String name) =>
    (profile: PersonalProfile(name: name), image: null, cleanupPending: false);

class MemoryProfiles implements ProfileStore {
  final entries = <String, ProfileSnapshot>{};
  int reads = 0;
  bool fail = false;
  Completer<ProfileSnapshot>? delayed;
  @override
  Future<ProfileSnapshot> load(String uid, SessionCheck active) async {
    reads++;
    if (fail) throw StateError('Storage');
    return delayed == null
        ? entries[uid] ?? snapshot('')
        : await delayed!.future;
  }

  @override
  Future<ProfileSnapshot> edit(String uid, SessionCheck active, String name,
      String phone, String address) async {
    if (fail) throw StateError('Storage');
    return entries[uid] = (
      profile: PersonalProfile(name: name, phone: phone, address: address),
      image: null,
      cleanupPending: false
    );
  }

  @override
  Future<ProfileSnapshot?> picture(
          String uid, SessionCheck active, ImageSource? source) async =>
      null;
  @override
  Future<bool> erase(String uid) async {
    entries.remove(uid);
    return true;
  }
}
