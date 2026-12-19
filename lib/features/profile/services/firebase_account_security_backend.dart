import 'package:firebase_auth/firebase_auth.dart';

import 'account_security.dart';

AccountIssue mapAuthError(String code) => switch (code) {
      'network-request-failed' => AccountIssue.offline,
      'too-many-requests' || 'quota-exceeded' => AccountIssue.throttled,
      'invalid-credential' ||
      'invalid-login-credentials' ||
      'wrong-password' =>
        AccountIssue.credentials,
      'requires-recent-login' ||
      'user-not-found' ||
      'invalid-user-token' ||
      'user-token-expired' ||
      'credential-too-old-login-again' =>
        AccountIssue.expired,
      'weak-password' ||
      'password-does-not-meet-requirements' ||
      'operation-not-allowed' =>
        AccountIssue.policy,
      'user-disabled' => AccountIssue.disabled,
      _ => AccountIssue.failed,
    };

class FirebaseAccountSecurityBackend implements AccountSecurityBackend {
  final FirebaseAuth auth;
  FirebaseAccountSecurityBackend(this.auth);
  @override
  AccountIdentity? get current {
    final u = auth.currentUser;
    return u == null
        ? null
        : AccountIdentity(
            u.uid,
            email: u.email,
            joined: u.metadata.creationTime,
            verified: u.emailVerified,
          );
  }

  @override
  Stream<String?> get sessions => auth.userChanges().map((u) => u?.uid);
  User _user(String uid) {
    final user = auth.currentUser;
    if (user == null || uid.isEmpty || user.uid != uid || user.email == null) {
      throw AccountIssue.unavailable;
    }
    return user;
  }

  Future<void> _call(
    Future<void> Function() action, {
    bool recovery = false,
  }) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      // Mask account-specific responses even on projects without enumeration protection.
      final issue = mapAuthError(e.code);
      if (recovery &&
          issue != AccountIssue.offline &&
          issue != AccountIssue.throttled &&
          e.code != 'operation-not-allowed') {
        if ([
          'user-not-found',
          'user-disabled',
          'invalid-credential',
          'invalid-email',
          'email-not-found',
        ].contains(e.code)) {
          return;
        }
        throw AccountIssue.failed;
      }
      throw issue;
    }
  }

  @override
  Future<void> reset(String email) =>
      _call(() => auth.sendPasswordResetEmail(email: email), recovery: true);
  @override
  Future<void> reauthenticate(String uid, String currentPassword) =>
      _call(() async {
        final user = _user(uid);
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: user.email!,
            password: currentPassword,
          ),
        );
      });
  @override
  Future<void> update(String uid, String newPassword) =>
      _call(() => _user(uid).updatePassword(newPassword));
  @override
  Future<void> sendVerification(String uid) =>
      _call(() => _user(uid).sendEmailVerification());
  @override
  Future<void> refresh(String uid) => _call(() => _user(uid).reload());
}
