import '../models/personal_profile.dart';

class AccountIdentity {
  final String uid;
  final String? email;
  final DateTime? joined;
  final bool verified;
  const AccountIdentity(
    this.uid, {
    this.email,
    this.joined,
    this.verified = false,
  });
}

enum AccountIssue {
  unavailable,
  offline,
  throttled,
  credentials,
  expired,
  policy,
  disabled,
  failed,
}

abstract interface class AccountSecurityBackend {
  AccountIdentity? get current;
  Stream<String?> get sessions;
  Future<void> reset(String email);
  Future<void> reauthenticate(String uid, String currentPassword);
  Future<void> update(String uid, String newPassword);
  Future<void> sendVerification(String uid);
  Future<void> refresh(String uid);
}

/// Shared across routes so closing and reopening a form cannot bypass a busy
/// operation or the resend timer. Firebase also enforces its own limits.
class AccountSecurity {
  final AccountSecurityBackend backend;
  final DateTime Function() now;
  AccountSecurity(this.backend, {this.now = DateTime.now});
  bool _resetting = false;
  final _busy = <String>{};
  final _until = <String, DateTime>{};
  Future<void> reset(String email) async {
    if (_resetting) throw AccountIssue.throttled;
    _resetting = true;
    try {
      await backend.reset(email.trim());
    } finally {
      _resetting = false;
    }
  }

  int seconds(String uid) {
    final deadline = _until[uid];
    if (deadline == null) return 0;
    final ms = deadline.difference(now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  bool sent(String uid) => _until.containsKey(uid);
  Future<void> _run(
    String uid,
    SessionCheck active,
    Future<void> Function() operation,
  ) async {
    if (!active() || backend.current?.uid != uid) {
      throw AccountIssue.unavailable;
    }
    if (!_busy.add(uid)) throw AccountIssue.throttled;
    try {
      await operation();
      if (!active() || backend.current?.uid != uid) {
        throw AccountIssue.unavailable;
      }
    } finally {
      _busy.remove(uid);
    }
  }

  Future<void> change(
    String uid,
    SessionCheck active,
    String oldValue,
    String newValue,
  ) =>
      _run(uid, active, () async {
        await backend.reauthenticate(uid, oldValue);
        if (!active() || backend.current?.uid != uid) {
          throw AccountIssue.unavailable;
        }
        await backend.update(uid, newValue);
      });
  Future<void> send(String uid, SessionCheck active) =>
      _run(uid, active, () async {
        if (backend.current!.verified) return;
        if (seconds(uid) > 0) throw AccountIssue.throttled;
        await backend.sendVerification(uid);
        _until[uid] = now().add(const Duration(seconds: 60));
      });
  Future<void> refresh(String uid, SessionCheck active) =>
      _run(uid, active, () => backend.refresh(uid));
}

AccountSecurity? accountSecurity;
