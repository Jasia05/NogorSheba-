import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_role.dart';
import '../state/auth_controller.dart';
import '../l10n/l10n.dart';

/// Firebase Authentication (email/password) + Firestore `officers/{uid}` role ডক।
/// Officer অ্যাকাউন্ট শুধু Firebase Console থেকে তৈরি হয় (README দেখুন)।
class FirebaseAuthBackend implements AuthBackend {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  FirebaseAuthBackend({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance;

  @override
  BackendUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Future<BackendUser> signIn(String email, String password) => _guard(() async {
        final cred = await _auth.signInWithEmailAndPassword(
            email: email, password: password);
        return _toUser(cred.user)!;
      });

  @override
  Future<BackendUser> signUp(String name, String email, String password) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
            email: email, password: password);
        await cred.user!.updateDisplayName(name);
        await cred.user!.reload();
        return BackendUser(
            uid: cred.user!.uid,
            email: email,
            displayName: name,
            createdAt: cred.user!.metadata.creationTime ?? DateTime.now());
      });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<OfficerProfile?> fetchOfficerProfile(String uid) => _guard(() async {
        final snap = await _db
            .doc('officers/$uid')
            .get(const GetOptions(source: Source.server));
        final data = snap.data();
        if (data == null) return null;
        final authority = MunicipalityAuthority.values
            .where((a) => a.name == data['authority'])
            .firstOrNull;
        if (authority == null) {
          throw AuthException(tr.authInvalidAuthority('${data['authority']}'));
        }
        return OfficerProfile(
          authority: authority,
          name: data['name'] as String? ??
              tr.authOfficerDefaultName(authority.shortName),
        );
      });

  static BackendUser? _toUser(User? u) => u == null
      ? null
      : BackendUser(
          uid: u.uid,
          email: u.email,
          displayName: u.displayName,
          createdAt: u.metadata.creationTime);

  static Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on FirebaseAuthException catch (e) {
      throw AuthException(switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'invalid-email' =>
          tr.authInvalidCredentials,
        'email-already-in-use' => tr.authEmailInUse,
        'weak-password' => tr.authWeakPassword,
        'user-disabled' => tr.authDisabled,
        'too-many-requests' => tr.authTooMany,
        'network-request-failed' => tr.authNoInternet,
        _ => tr.authFailedCode(e.code),
      });
    } on FirebaseException catch (e) {
      throw AuthException(e.code == 'unavailable'
          ? tr.authNoInternet
          : tr.authVerifyFailed(e.code));
    }
  }
}
