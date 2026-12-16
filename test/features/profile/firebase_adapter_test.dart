import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/profile/services/account_security.dart';
import 'package:flutter_application_1/features/profile/services/firebase_account_security_backend.dart';

// Only local doubles. No Firebase app, plugin channel, address or password is provisioned.
class _Metadata extends Fake implements UserMetadata {
  @override
  DateTime? get creationTime => null;
}

class _Credential extends Fake implements UserCredential {}

class _User extends Fake implements User {
  final calls = <String>[];
  @override
  String get uid => 'a';
  @override
  String get email => 'a@example.test';
  @override
  UserMetadata get metadata => _Metadata();
  @override
  bool emailVerified = false;
  @override
  Future<UserCredential> reauthenticateWithCredential(
      AuthCredential credential) async {
    expect(credential.providerId, 'password');
    calls.add('reauthenticate');
    return _Credential();
  }

  @override
  Future<void> updatePassword(String newPassword) async => calls.add('update');
  @override
  Future<void> sendEmailVerification(
      [ActionCodeSettings? actionCodeSettings]) async {
    expect(actionCodeSettings, isNull);
    calls.add('email');
  }

  @override
  Future<void> reload() async {
    calls.add('reload');
    emailVerified = true;
  }
}

class _Auth extends Fake implements FirebaseAuth {
  @override
  final _User currentUser = _User();
  String? failure;
  @override
  Future<void> sendPasswordResetEmail(
      {required String email, ActionCodeSettings? actionCodeSettings}) async {
    expect(actionCodeSettings, isNull);
    if (failure != null) throw FirebaseAuthException(code: failure!);
  }
}

void main() {
  late _Auth sdk;
  late FirebaseAccountSecurityBackend backend;
  setUp(() {
    sdk = _Auth();
    backend = FirebaseAccountSecurityBackend(sdk);
  });
  test('reset has the same outcome for success, missing and disabled users',
      () async {
    for (final code in [
      null,
      'user-disabled',
      'user-not-found',
      'invalid-credential'
    ]) {
      sdk.failure = code;
      await backend.reset('a@example.test');
    }
  });
  test('reset preserves connectivity and quota feedback', () async {
    sdk.failure = 'network-request-failed';
    await expectLater(
        backend.reset('a@example.test'), throwsA(AccountIssue.offline));
    sdk.failure = 'too-many-requests';
    await expectLater(
        backend.reset('a@example.test'), throwsA(AccountIssue.throttled));
  });
  test('SDK adapter sends verification on request and rereads after reload',
      () async {
    expect(backend.current!.joined, isNull);
    expect(backend.current!.verified, isFalse);
    await backend.sendVerification('a');
    await backend.refresh('a');
    expect(backend.current!.verified, isTrue);
    expect(sdk.currentUser.calls, ['email', 'reload']);
  });
  test('adapter constructs email credential before updating fake user',
      () async {
    await AccountSecurity(backend).change('a', () => true, 'a' * 8, 'b' * 9);
    expect(sdk.currentUser.calls, ['reauthenticate', 'update']);
  });
  test('adapter refuses to modify the wrong Firebase user', () async {
    await expectLater(
        backend.update('b', 'b' * 9), throwsA(AccountIssue.unavailable));
    await expectLater(
        backend.sendVerification('b'), throwsA(AccountIssue.unavailable));
    expect(sdk.currentUser.calls, isEmpty);
  });
}
