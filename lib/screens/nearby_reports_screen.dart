import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../services/notification_service.dart';
import '../features/offline/services/notice_policy.dart';
import '../state/auth_controller.dart';
import '../services/location_service.dart';
import '../services/report_integrity.dart';
import '../state/hazard_store.dart';
import '../widgets/complaint_widgets.dart';
import 'report_details_screen.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// আশেপাশের খোলা রিপোর্ট (Pending ও গৃহীত) — কাছে থাকলে "আমিও দেখেছি" চাপা যায়।
/// ফোনে থাকা (sync হওয়া) রিপোর্ট থেকে, তাই অফলাইনেও দেখায়।
class NearbyReportsScreen extends StatefulWidget {
  const NearbyReportsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const NearbyReportsScreen()));

  @override
  State<NearbyReportsScreen> createState() => _NearbyReportsScreenState();
}

class _NearbyReportsScreenState extends State<NearbyReportsScreen> {
  Position? _position;
  bool _locating = true;

  @override
  void initState() {
    super.initState();
    _locate();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final user = authController.currentUser;
    final p = await currentPosition();
    if (!mounted) return;
    if (!identical(user, authController.currentUser)) {
      setState(() {
        _position = null;
        _locating = false;
      });
      return;
    }
    if (p != null) {
      NotificationService.instance.nearby(p);
    }
    setState(() {
      _position = p;
      _locating = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.homeNearby),
        actions: [
          IconButton(
            tooltip: tr.refreshLocation,
            icon: const Icon(Icons.my_location_rounded),
            onPressed: _locating ? null : _locate,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([hazardStore, authController]),
        builder: (context, _) => _body(),
      ),
    );
  }

  Widget _body() {
    final p = _position;
    if (_locating && p == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (p == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(tr.nearbyNoLocation,
              textAlign: TextAlign.center,
              style: TextStyle(color: pal.textMuted)),
        ),
      );
    }
    final user = authController.currentUser;
    final items = [
      for (final r in hazardStore.all)
        if (user != null &&
            r.isUserSubmitted &&
            r.status != ComplaintStatus.repaired &&
            r.latitude.abs() <= 90 &&
            r.longitude.abs() <= 180 &&
            (sharedReport(r, user) || (!r.uploaded && r.reporterId == user.id)))
          (
            report: r,
            meters:
                metersBetween(p.latitude, p.longitude, r.latitude, r.longitude)
          ),
    ].where((e) => e.meters <= kNearbyReportsRadiusMeters).toList()
      ..sort((a, b) => a.meters.compareTo(b.meters));

    if (items.isEmpty) {
      return Center(
        child: Text(tr.nearbyEmpty(num0(kNearbyReportsRadiusMeters.round())),
            textAlign: TextAlign.center,
            style: TextStyle(color: pal.textMuted)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final (:report, :meters) = items[i];
        final close = meters <= kSeeItTooRadiusMeters;
        final people = report.confirmationCount - 1 + report.witnessCount;
        return Material(
          color: pal.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => ReportDetailsScreen.open(context, report.id),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                ComplaintThumbnail(
                    photoPath: report.photoPath,
                    photoUrl: report.photoUrl,
                    fallbackIcon: report.typeIcon,
                    size: 60),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${report.type.emoji} ${report.type.label}",
                            style: TextStyle(
                                color: pal.text, fontWeight: FontWeight.bold)),
                        Text(
                            [
                              tr.metersAway(num0(meters.round())),
                              report.status.citizenLabel,
                              if (people > 0) '👥 ${num0(people)}'
                            ].join(' · '),
                            style:
                                TextStyle(color: pal.textMuted, fontSize: 12)),
                        if (close)
                          Text(tr.youCanConfirm,
                              style: TextStyle(color: pal.info, fontSize: 12)),
                      ]),
                ),
                Icon(Icons.chevron_right, color: pal.textMuted),
              ]),
            ),
          ),
        );
      },
    );
  }
}
