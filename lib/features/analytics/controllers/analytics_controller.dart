import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../l10n/l10n.dart';
import '../../../state/auth_controller.dart';
import '../../../state/hazard_store.dart';
import '../../../services/sync_service.dart';
import '../../profile/services/account_security.dart';
import '../models/analytics_data.dart';
import '../services/metrics.dart';
import '../services/report_view.dart';
import '../services/report_export.dart';

class AnalyticsController extends ChangeNotifier {
  final AuthController auth;
  final AccountSecurityBackend? identity;
  final HazardStore store;
  final SyncService? sync;
  final DateTime Function() clock;
  final ReportExport exporter;
  AppUser? _owner;
  StreamSubscription<String?>? _sub;
  bool _disposed = false;
  bool failed = false, busy = false;
  int _version = 0;
  Analysis? _data;
  Selection _filters = const Selection();
  Period period = Period.month;
  AnalyticsController(
      {required this.auth,
      required this.identity,
      required this.store,
      this.sync,
      this.clock = DateTime.now,
      this.exporter = const ReportExport()})
      : _owner = auth.currentUser {
    if (!active) {
      _owner = null;
      return;
    }
    auth.addListener(_check);
    store.addListener(refresh);
    sync?.addListener(_check);
    _sub = identity!.sessions.listen((uid) {
      if (uid != _owner?.id) {
        _expire();
      } else {
        _check();
      }
    }, onError: (Object _) => _expire(), onDone: _expire);
    scheduleMicrotask(refresh);
  }
  bool get active =>
      !_disposed &&
      _owner != null &&
      identical(auth.currentUser, _owner) &&
      Scope.valid(_owner, identity?.current?.uid);
  Analysis? get data => active ? _data : null;
  void _check() {
    if (!active) {
      _expire();
    } else {
      notifyListeners();
    }
  }

  void _detach() {
    auth.removeListener(_check);
    store.removeListener(refresh);
    sync?.removeListener(_check);
    _sub?.cancel();
    _sub = null;
    _version++;
    _data = null;
    _owner = null;
    _filters = const Selection();
    busy = false;
  }

  void _expire() {
    if (_disposed || _owner == null) return;
    _detach();
    notifyListeners();
  }

  void refresh() {
    if (!active) {
      _expire();
      return;
    }
    _version++;
    try {
      final now = clock();
      final input =
          Scope.select(_owner!, identity!.current?.uid, store.all, now);
      _data = Analysis(input, _filters, now);
      failed = false;
    } catch (_) {
      _data = null;
      failed = true;
    }
    _check();
  }

  void apply(Selection value) {
    if (!active || !value.valid) return;
    _filters = value;
    refresh();
  }

  void group(Period value) {
    if (!active) return;
    period = value;
    _version++;
    notifyListeners();
  }

  ReportView view(AppLocalizations l) => ReportView(data!, l,
      period: period, lastSync: sync?.lastSyncAt, online: sync?.isOnline);
  Future<bool> export(Format format, AppLocalizations l) async {
    if (!active || busy || data == null) return false;
    // Select again from the current session before creating any output.
    refresh();
    if (data == null) return false;
    final revision = _version;
    bool valid() => active && revision == _version;
    busy = true;
    notifyListeners();
    try {
      if (!valid()) return false;
      await exporter.send(view(l), format, valid);
      return valid();
    } finally {
      if (!_disposed) {
        busy = false;
        _check();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _detach();
    super.dispose();
  }
}
