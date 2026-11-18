import 'package:flutter/foundation.dart';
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
          if (id != null && id.isNotEmpty) appNavigation.openReport(id);
        },
      );
      _ready = true;
      // অ্যাপ বন্ধ থাকা অবস্থায় নোটিফিকেশন চেপে খোলা হলে
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final id = launch?.notificationResponse?.payload;
      if ((launch?.didNotificationLaunchApp ?? false) && id != null) {
        appNavigation.openReport(id);
      }
    } catch (e) {
      debugPrint("⚠️ Notifications unavailable: $e");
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
      debugPrint("Notification permission error: $e");
      return false;
    }
  }

  /// HazardStore.onRemoteChanges থেকে ডাকা হয়।
  Future<void> handle(List<RemoteChange> changes,
      {required String? uid}) async {
    if (!_ready || changes.isEmpty) return;
    if (!appSettings.notifyMyReports && !appSettings.notifyNearby) return;
    Position? me;
    if (appSettings.notifyNearby) {
      try {
        me = await Geolocator.getLastKnownPosition();
      } catch (_) {}
    }
    final notices = noticesFor(changes,
        uid: uid,
        mine: appSettings.notifyMyReports,
        nearby: appSettings.notifyNearby,
        myLat: me?.latitude,
        myLng: me?.longitude);
    for (final n in notices) {
      try {
        await _plugin.show(
          id: n.reportId.hashCode & 0x7fffffff,
          title: n.title,
          body: n.body,
          payload: n.reportId,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
                'report_updates', tr.notifChannel,
                channelDescription: tr.notifChannelDesc,
                importance: Importance.high,
                priority: Priority.high),
            iOS: const DarwinNotificationDetails(
                presentAlert: true, presentSound: true),
            macOS: const DarwinNotificationDetails(
                presentAlert: true, presentSound: true),
          ),
        );
      } catch (e) {
        debugPrint("Notification failed: $e");
      }
    }
  }
}
