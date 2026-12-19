import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../features/offline/services/notice_policy.dart';
import '../features/profile/services/account_security.dart';
import '../state/auth_controller.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';

import '../config/app_constants.dart';
import '../l10n/l10n.dart';
import '../models/hazard_model.dart';
import '../models/user_role.dart';
import '../state/app_navigation.dart';
import '../state/app_settings.dart';
import '../state/hazard_store.dart';
import 'report_integrity.dart';

/// একটি নোটিফিকেশন (কোন রিপোর্ট, শিরোনাম, লেখা)।
class AppNotice {
  final String reportId, title, body;
  const AppNotice(this.reportId, this.title, this.body);
}

/// সার্ভার থেকে আসা পরিবর্তন → কোন নোটিফিকেশন দেখাতে হবে (UI ছাড়া, টেস্টযোগ্য)।
/// নিজের রিপোর্ট: গৃহীত / মেরামত / আবার পর্যালোচনায়। কাছের (ঐচ্ছিক): মেরামত বা
/// অন্যরা নিশ্চিত করেছেন। নিজের করা পরিবর্তনে (যেমন নিজে আবার খোলা) নোটিফিকেশন নয়।
List<AppNotice> noticesFor(
  List<RemoteChange> changes, {
  required String? uid,
  required bool mine,
  required bool nearby,
  double? myLat,
  double? myLng,
}) {
  if (uid == null) return const [];
  final out = <AppNotice>[];
  for (final c in changes) {
    final r = c.report;
    final place = r.address ??
        "${r.latitude.toStringAsFixed(4)}, ${r.longitude.toStringAsFixed(4)}";
    final isMine = r.reporterId == uid || r.confirmedBy.contains(uid);
    if (isMine) {
      if (!mine || c.previousStatus == r.status) continue;
      final lastBy = r.history.isEmpty ? null : r.history.last.by;
      if (lastBy == uid) continue; // নিজেই করেছি
      switch (r.status) {
        case ComplaintStatus.inProgress:
          out.add(AppNotice(
              r.id,
              tr.notifAcceptedTitle,
              tr.notifAcceptedBody(
                  r.type.label, place, r.authority.shortName)));
        case ComplaintStatus.repaired:
          out.add(AppNotice(
              r.id,
              tr.notifRepairedTitle,
              tr.notifRepairedBody(
                  r.type.label, place, num0(kFixVerdictWindow.inDays))));
        case ComplaintStatus.pending:
          out.add(AppNotice(r.id, tr.notifSentBackTitle,
              tr.notifReportBody(r.type.label, place)));
      }
      continue;
    }
    if (!nearby || myLat == null || myLng == null) continue;
    if (metersBetween(myLat, myLng, r.latitude, r.longitude) >
        kNearbyNotifyMeters) {
      continue;
    }
    if (r.status == ComplaintStatus.repaired &&
        c.previousStatus != ComplaintStatus.repaired) {
      out.add(AppNotice(r.id, tr.notifNearbyRepairedTitle,
          tr.notifReportBody(r.type.label, place)));
    } else if (r.witnessCount > c.previousWitnessCount &&
        !r.witnessUids.contains(uid)) {
      out.add(AppNotice(
          r.id,
          tr.notifNearbyConfirmedTitle,
          tr.notifNearbyConfirmedBody(
              r.type.label, place, num0(r.witnessCount))));
    }
  }
  return out;
}

/// ফোনের লোকাল নোটিফিকেশন (কোনো সার্ভার নয়)। চাপলে সেই রিপোর্ট খোলে।
class NotificationService {
  NotificationService._();
  @visibleForTesting
  NotificationService.testing(
      this._session, this._store, this._allowed, this._send, this._cancel,
      {DateTime Function()? clock,
      Future<Position?> Function()? location,
      bool Function()? active}) {
    _clock = clock ?? DateTime.now;
    _location = location;
    _foreground = active;
    _ready = true;
  }
  AppUser? Function() _session = () {
    final user = authController.currentUser;
    return user?.id == accountSecurity?.backend.current?.uid ? user : null;
  };
  HazardStore _store = hazardStore;
  Future<bool> Function()? _allowed;
  Future<void> Function(AppNotice, String?)? _send;
  Future<void> Function()? _cancel;
  AppUser? _owner;
  String? _launch;
  int _epoch = 0;
  Future<void> _queue = Future.value();
  final proximity = ProximityPolicy();
  bool riding = false;
  DateTime Function() _clock = DateTime.now;
  Future<Position?> Function()? _location;
  bool Function()? _foreground;
  bool get _active =>
      _foreground?.call() ??
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  void rideWarning(String id) => proximity.suppress(id, _clock());

  Future<void> _enqueue(Future<void> Function() work) {
    _queue = _queue.then((_) => work()).catchError((Object _) {
      // Local platform failures must not fail a report pull.
    });
    return _queue;
  }

  bool _current(int epoch) =>
      _ready &&
      epoch == _epoch &&
      _owner != null &&
      identical(_owner, _session());

  Future<void> sessionChanged() {
    final old = _owner;
    final owner = _session();
    if (identical(old, owner) && _launch == null && _epoch > 0) return _queue;
    _owner = owner;
    final epoch = ++_epoch;
    proximity.reset();
    appNavigation.pendingReportId = null;
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      final policy = owner == null ? null : NoticePolicy(prefs, owner);
      final previous = prefs.getString('notice.owner');
      if (old != null || previous != policy?.scope || owner == null) {
        if (old != null) await NoticePolicy(prefs, old).invalidateTaps();
        if (previous != null && previous != policy?.scope) {
          for (final k in prefs
              .getKeys()
              .where((k) => k.startsWith('${previous}tap.'))) {
            await prefs.remove(k);
          }
        }
        try {
          if (_ready) await (_cancel?.call() ?? _plugin.cancelAll());
        } catch (_) {}
      }
      if (policy == null) {
        await prefs.remove('notice.owner');
      } else {
        await prefs.setString('notice.owner', policy.scope);
      }
      final launch = _launch;
      _launch = null;
      if (launch != null && policy != null && _current(epoch)) {
        _open(policy, launch);
      }
    });
  }

  void _open(NoticePolicy policy, String token) {
    final id = policy.resolve(token, _store.all);
    if (id != null) appNavigation.openReport(id);
  }

  Future<void> tapped(String token) {
    final epoch = _epoch;
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      if (_current(epoch)) _open(NoticePolicy(prefs, _owner!), token);
    });
  }

  bool canOpen(String id) {
    final owner = _session();
    if (owner == null || owner.isOfficer || !identical(owner, _owner)) {
      return false;
    }
    final records = _store.all.where((r) => r.id == id);
    return records.length == 1 &&
        sharedReport(records.single, owner) &&
        personal(records.single, owner.id);
  }

  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          macOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final id = response.payload;
          if (id != null && id.isNotEmpty) tapped(id);
        },
      );
      _ready = true;
      // অ্যাপ বন্ধ থাকা অবস্থায় নোটিফিকেশন চেপে খোলা হলে
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final id = launch?.notificationResponse?.payload;
      if ((launch?.didNotificationLaunchApp ?? false) && id != null) {
        _launch = id;
      }
    } catch (e) {
      debugPrint("⚠️ Notifications unavailable");
    }
  }

  Future<bool> requestPermission() async {
    try {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(
                alert: true, badge: false, sound: true) ??
            false;
      }
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    } catch (e) {
      debugPrint("Notification permission unavailable");
      return false;
    }
  }

  Future<bool> _permitted() async {
    try {
      if (_allowed != null) return await _allowed!();
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<Position?> _fix([Position? supplied]) async {
    if (!appSettings.notifyNearby || riding || !_active) return null;
    try {
      if (_location != null) return await _location!();
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return null;
      }
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      final p = supplied ?? await Geolocator.getLastKnownPosition();
      return validFix(p, _clock()) ? p : null;
    } catch (_) {
      return null;
    }
  }

  /// Queued after the last page. The first complete pull seeds a quiet baseline.
  Future<void> pulled(String uid) {
    final epoch = _epoch;
    return _enqueue(() async {
      final prefs = await SharedPreferences.getInstance();
      if (!_current(epoch) || _owner!.id != uid) return;
      final policy = NoticePolicy(prefs, _owner!);
      if (!policy.established) {
        await policy.finishPull();
        return;
      }
      if (appSettings.notifyNearby) await _checkNearby(epoch, null);
    });
  }

  Future<void> nearby(Position fix) {
    final epoch = _epoch;
    return _enqueue(() => _checkNearby(epoch, fix));
  }

  Future<void> _checkNearby(int epoch, Position? input) async {
    if (!_current(epoch) || !appSettings.notifyNearby || riding || !_active) {
      return;
    }
    final fix = await _fix(input);
    if (fix == null || !await _permitted() || !_current(epoch)) return;
    final hazard = proximity.evaluate(_store.all, _owner!, fix, _clock(),
        foreground: _active,
        ride: riding,
        enabled: appSettings.notifyNearby,
        permitted: true);
    if (hazard != null) {
      await _deliver(
          AppNotice(hazard.id, '${tr.offNearby} · ${hazard.type.label}',
              tr.offCaution),
          null,
          critical: true);
    }
  }

  Future<void> handle(List<RemoteChange> changes, {required String? uid}) {
    final epoch = _epoch;
    return _enqueue(() async {
      if (!_current(epoch) || uid != _owner!.id || changes.isEmpty) return;
      final user = _owner!;
      final policy = NoticePolicy(await SharedPreferences.getInstance(), user);
      final me = await _fix();
      final allowed = await _permitted();
      final byId = <String, HazardReport?>{};
      for (final report in _store.all) {
        byId[report.id] = byId.containsKey(report.id) ? null : report;
      }
      for (final change in changes) {
        final r = change.report;
        if (!_current(epoch)) return;
        if (!sharedReport(r, user) ||
            byId[r.id]?.status != r.status ||
            !sharedReport(byId[r.id]!, user)) {
          continue;
        }
        final mine = personal(r, user.id);
        if (mine && !await policy.transition(change)) continue;
        if (!policy.established || !allowed || !_current(epoch)) continue;
        if (!mine && (riding || !_active || !validFix(me, _clock()))) {
          continue;
        }
        final notices = noticesFor([change],
            uid: uid,
            mine: appSettings.notifyMyReports,
            nearby: appSettings.notifyNearby,
            myLat: me?.latitude,
            myLng: me?.longitude);
        if (notices.isEmpty) continue;
        if (!mine) {
          // A critical proximity alert takes priority over a simultaneous
          // community confirmation at the same site.
          if (ProximityPolicy.eligible(r, user) &&
              me != null &&
              metersBetween(
                      me.latitude, me.longitude, r.latitude, r.longitude) <=
                  ProximityPolicy.radius) {
            continue;
          }
          final key = '${policy.scope}community.${r.id}';
          final seen = '${r.status.name}.${r.witnessCount}.${r.reopenCount}';
          if (policy.prefs.getString(key) == seen ||
              !await policy.prefs.setString(key, seen)) {
            continue;
          }
        }
        final payload = mine ? await policy.token(r) : null;
        if (!_current(epoch)) return;
        if (mine
            ? !appSettings.notifyMyReports
            : !appSettings.notifyNearby || riding) {
          continue;
        }
        final title = r.status == ComplaintStatus.inProgress &&
                change.previousStatus == ComplaintStatus.repaired
            ? tr.offReopen
            : notices.single.title;
        await _deliver(AppNotice(r.id, title, tr.offNotice), payload);
      }
    });
  }

  Future<void> _deliver(AppNotice notice, String? payload,
      {bool critical = false}) async {
    if (_send != null) return _send!(notice, payload);
    try {
      await _plugin.show(
          id: notice.reportId.hashCode & 0x7fffffff,
          title: notice.title,
          body: notice.body,
          payload: payload,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
                critical ? 'nearby_critical' : 'report_updates',
                critical ? tr.offNearby : tr.notifChannel,
                channelDescription:
                    critical ? tr.offCaution : tr.notifChannelDesc,
                visibility: NotificationVisibility.private,
                importance: Importance.high,
                priority: Priority.high),
            iOS: const DarwinNotificationDetails(
                presentAlert: true, presentSound: true),
            macOS: const DarwinNotificationDetails(
                presentAlert: true, presentSound: true),
          ));
    } catch (_) {}
  }
}
