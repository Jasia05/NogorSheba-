import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/user_role.dart';
import '../../../state/auth_controller.dart';
import '../models/personal_profile.dart';
import '../services/account_security.dart';
import '../services/profile_store.dart';

/// Bound once to one authorized session. Losing either identity permanently
/// invalidates this route, even if the same account signs back in later.
class ProfileController extends ChangeNotifier {
  final AuthController auth;
  final AccountSecurity security;
  final ProfileStore store;
  AppUser? _owner;
  StreamSubscription<String?>? _sessions;
  bool _ended = false;
  bool busy = false, loadFailed = false;
  ProfileSnapshot? _snapshot;

  ProfileController(this.auth, this.security, this.store)
      : _owner = auth.currentUser {
    if (!active()) {
      _ended = true;
      _owner = null;
      return;
    }
    auth.addListener(_check);
    _sessions = security.backend.sessions.listen(
      (uid) {
        if (uid != _owner?.id) {
          _invalidate();
        } else {
          _check();
        }
      },
      onError: (Object _) => _invalidate(),
      onDone: _invalidate,
    );
    unawaited(load());
  }
  bool active() =>
      !_ended &&
      _owner != null &&
      _owner!.id.trim().isNotEmpty &&
      identical(auth.currentUser, _owner) &&
      security.backend.current?.uid == _owner!.id;
  AppUser? get owner => active() ? _owner : null;
  AccountIdentity? get identity => active() ? security.backend.current : null;
  ProfileSnapshot? get data => active() ? _snapshot : null;
  String get fullName {
    final name = data?.profile.name ?? '';
    if (name.isNotEmpty) return name;
    final original = owner?.displayName;
    return original == null || original == identity?.email ? '' : original;
  }

  void _check() {
    if (!active()) {
      _invalidate();
    } else {
      notifyListeners();
    }
  }

  void _invalidate() {
    if (_ended) return;
    _ended = true;
    _snapshot = null;
    busy = false;
    _detach();
    notifyListeners();
  }

  void _detach() {
    _owner = null;
    auth.removeListener(_check);
    _sessions?.cancel();
    _sessions = null;
  }

  Future<bool> _run(Future<ProfileSnapshot?> Function(String uid) task) async {
    if (!active() || busy) return false;
    final uid = _owner!.id;
    busy = true;
    notifyListeners();
    try {
      if (!active()) return false;
      final result = await task(uid);
      if (!active() || result == null) return false;
      _snapshot = result;
      return true;
    } finally {
      busy = false;
      if (!_ended) _check();
    }
  }

  Future<void> load() async {
    if (!active() || busy) return;
    loadFailed = false;
    try {
      await _run((uid) => store.load(uid, active));
    } catch (_) {
      if (active()) {
        loadFailed = true;
        notifyListeners();
      }
    }
  }

  Future<bool> edit(String name, String phone, String address) =>
      _run((uid) => store.edit(uid, active, name, phone, address));
  Future<bool> picture(ImageSource? source) =>
      _run((uid) => store.picture(uid, active, source));
  @override
  void dispose() {
    _ended = true;
    _snapshot = null;
    _detach();
    super.dispose();
  }
}
