import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../models/user_role.dart';
import '../services/location_service.dart';
import '../services/report_integrity.dart';
import '../services/severity.dart';
import '../services/sync_service.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import '../widgets/complaint_widgets.dart';
import '../widgets/detection_photo.dart';
import '../widgets/accountability_widgets.dart';
import '../widgets/ai_info.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// একটি রিপোর্টের পাবলিক বিবরণ (ম্যাপ, কাছের রিপোর্ট ও My Reports থেকে খোলে)।
/// নাগরিক এখান থেকে "আমিও দেখেছি" চাপতে পারেন।
class ReportDetailsScreen extends StatefulWidget {
  final String reportId;
  const ReportDetailsScreen({super.key, required this.reportId});

  static Future<void> open(BuildContext context, String reportId) =>
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ReportDetailsScreen(reportId: reportId)));

  @override
  State<ReportDetailsScreen> createState() => _ReportDetailsScreenState();
}

class _ReportDetailsScreenState extends State<ReportDetailsScreen> {
  bool _confirming = false;
  String? _confirmStatus; // GPS অপেক্ষা বা কেন হলো না

  HazardReport? get _report =>
      hazardStore.all.where((r) => r.id == widget.reportId).firstOrNull;

  /// বর্তমান GPS নিয়ে (≤ ২০ সেকেন্ড, নির্ভুল হওয়া পর্যন্ত) "আমিও দেখেছি" রেকর্ড।
  Future<void> _seeItToo(HazardReport r) async {
    final uid = authController.currentUser?.id;
    setState(() {
      _confirming = true;
      _confirmStatus = tr.gettingGps;
    });
    Position? best;
    if (await ensureLocationPermission()) {
      try {
        await for (final p in Geolocator.getPositionStream(
                locationSettings: const LocationSettings(
                    accuracy: LocationAccuracy.best, distanceFilter: 0))
            .timeout(const Duration(seconds: 20))) {
          if (best == null || p.accuracy < best.accuracy) best = p;
          if (mounted) {
            setState(() =>
                _confirmStatus = tr.waitingForGpsAcc(num0(p.accuracy.round())));
          }
          if (p.accuracy <= kReportMaxGpsAccuracyMeters) break;
        }
      } catch (_) {
        // timeout: যা পাওয়া গেছে তা দিয়েই যাচাই
      }
    }
    if (!mounted) return;
    final problem = best == null
        ? tr.locationUnavailable
        : seeItTooProblem(r,
            uid: uid,
            userLat: best.latitude,
            userLng: best.longitude,
            accuracy: best.accuracy);
    if (problem != null) {
      setState(() {
        _confirming = false;
        _confirmStatus = problem;
      });
      return;
    }
    hazardStore.addWitness(
        r,
        WitnessRecord(
          uid: uid!,
          at: DateTime.now(),
          latitude: best!.latitude,
          longitude: best.longitude,
          accuracy: best.accuracy,
        ));
    setState(() {
      _confirming = false;
      _confirmStatus = null;
    });
    final online = syncService?.isOnline ?? false;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(online ? tr.seeSent : tr.seeSaved)));
    if (online) syncService?.syncNow();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: hazardStore,
      builder: (context, _) {
        final r = _report;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr.reportDetailsTitle),
          ),
          body: r == null
              ? Center(
                  child: Text(tr.reportNotFound,
                      style: TextStyle(color: pal.textMuted)))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: _content(r),
                ),
        );
      },
    );
  }

  List<Widget> _content(HazardReport r) {
    final fmt = dateFmt('dd MMM yyyy, hh:mm a');
    final people = r.confirmationCount - 1 + r.witnessCount;
    return [
      if (r.photoPath != null || r.photoUrl != null)
        PhotoWithDetections(
          path: r.photoPath,
          url: r.photoUrl,
          detections: r.allDetections,
          maxHeight: 280,
        )
      else
        ComplaintThumbnail(
            photoPath: null,
            fallbackIcon: r.typeIcon,
            size: 140,
            width: double.infinity),
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text("${r.type.emoji} ${r.type.label}",
              style: TextStyle(
                  color: pal.text, fontSize: 18, fontWeight: FontWeight.bold)),
          StatusChip(status: r.status, citizenView: true),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 6, children: [
        AiVerifiedBadge(confidence: r.aiConfidence ?? 0),
        SeverityIndicator(severity: r.severity),
      ]),
      AiInfoLine(confidence: r.aiConfidence, modelVersion: r.modelVersion),
      if (r.wasCorrectedByOfficer)
        Text(tr.correctedByOfficer,
            style: TextStyle(color: pal.caution, fontSize: 12)),
      const SizedBox(height: 12),
      _row(
          Icons.place_rounded,
          r.address ??
              "${r.latitude.toStringAsFixed(5)}, ${r.longitude.toStringAsFixed(5)}"),
      _row(Icons.account_balance_rounded, r.authority.fullName),
      _row(Icons.schedule_rounded, tr.reportedAt(fmt.format(r.timestamp))),
      if (r.severity > 0)
        _row(Icons.speed_rounded,
            tr.severityLine(num0(r.severity), severityLevelName(r.severity))),
      if ((r.description ?? '').isNotEmpty)
        _row(Icons.chat_bubble_outline_rounded, r.description!),
      const SizedBox(height: 8),
      _row(
          Icons.groups_rounded,
          people == 0
              ? tr.noOneConfirmed
              : tr.seenByOthers(people, num0(people)),
          color: pal.info),
      const SizedBox(height: 12),
      if (FixQuestionCard.shows(r)) ...[
        FixQuestionCard(report: r),
        const SizedBox(height: 12),
      ],
      if (authController.currentUser?.role == UserRole.citizen &&
          r.status != ComplaintStatus.repaired)
        _seeItTooSection(r),
      if (BeforeAfterPhotos.hasAfter(r)) ...[
        const SizedBox(height: 16),
        BeforeAfterPhotos(report: r),
      ],
      const SizedBox(height: 16),
      ReportTimeline(report: r),
    ];
  }

  Widget _seeItTooSection(HazardReport r) {
    final uid = authController.currentUser?.id;
    // অবস্থান ছাড়া যে কারণে চাপা যাবে না (নিজের, আগেই করা, বন্ধ)
    final fixed = seeItTooProblem(r,
        uid: uid, userLat: r.latitude, userLng: r.longitude, accuracy: 0);
    final done = uid != null && r.witnessUids.contains(uid);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: fixed != null || _confirming ? null : () => _seeItToo(r),
            icon: _confirming
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Icon(done ? Icons.check_circle : Icons.visibility_rounded),
            label: Text(done ? tr.youConfirmed : tr.seeItTooButton),
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.info,
              foregroundColor: pal.onPrimary,
              disabledBackgroundColor: pal.outline,
              disabledForegroundColor: pal.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _confirmStatus ??
              (done
                  ? tr.thankYou
                  : fixed ?? tr.seeHint(num0(kSeeItTooRadiusMeters.round()))),
          style: TextStyle(color: pal.textMuted, fontSize: 12),
        ),
      ]),
    );
  }

  Widget _row(IconData icon, String text, {Color? color}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: color ?? pal.textMuted),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style:
                      TextStyle(color: color ?? pal.textMuted, fontSize: 14))),
        ]),
      );
}
