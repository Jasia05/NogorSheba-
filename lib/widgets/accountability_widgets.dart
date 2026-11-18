import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../services/accountability.dart';
import '../services/photo_storage.dart';
import '../services/sync_service.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import 'complaint_widgets.dart';
import '../l10n/l10n.dart';
import '../services/photo_privacy.dart';
import '../config/app_theme.dart';
import '../config/platform_features.dart';

/// "X দিন ধরে খোলা" / "X দিনে মেরামত" + সময়সহ status টাইমলাইন।
class ReportTimeline extends StatelessWidget {
  final HazardReport report;
  const ReportTimeline({super.key, required this.report});

  static IconData _icon(String kind) => switch (kind) {
        StatusEvent.submitted => Icons.flag_rounded,
        StatusEvent.accepted => Icons.engineering_rounded,
        StatusEvent.sentBack => Icons.undo_rounded,
        StatusEvent.repaired => Icons.build_circle_rounded,
        StatusEvent.reopened => Icons.replay_rounded,
        StatusEvent.fixConfirmed => Icons.verified_rounded,
        _ => Icons.circle,
      };

  /// অবস্থার অর্থবহ রঙ: জমা/ফেরত/আবার খোলা = অপেক্ষমাণ (কমলা), গৃহীত = নীল, মেরামত = সবুজ।
  static Color _color(String kind) => switch (kind) {
        StatusEvent.accepted => pal.inProgress,
        StatusEvent.repaired || StatusEvent.fixConfirmed => pal.resolved,
        StatusEvent.submitted ||
        StatusEvent.reopened ||
        StatusEvent.sentBack =>
          pal.pending,
        _ => pal.primary,
      };

  @override
  Widget build(BuildContext context) {
    final r = report;
    final now = DateTime.now();
    final days = daysOpen(r, now);
    final fmt = dateFmt('dd MMM yyyy, hh:mm a');
    final events = timelineOf(r);
    final outcome = fixOutcome(r, now);
    final headline = r.status == ComplaintStatus.repaired
        ? tr.fixedInDays(days, num0(days))
        : tr.openForDays(days, num0(days));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(
            r.status == ComplaintStatus.repaired
                ? Icons.check_circle_rounded
                : Icons.timelapse_rounded,
            color: r.status == ComplaintStatus.repaired
                ? pal.success
                : pal.warning),
        const SizedBox(width: 8),
        Expanded(
          child: Text(headline,
              style: TextStyle(
                  color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        if (r.wasReopened)
          _pill(tr.reopenedTimes(num0(r.reopenCount)), pal.danger),
      ]),
      if (outcome == FixOutcome.autoConfirmed)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(tr.autoConfirmed(num0(kFixVerdictWindow.inDays)),
              style: TextStyle(color: pal.textMuted, fontSize: 12)),
        ),
      const SizedBox(height: 10),
      for (var i = 0; i < events.length; i++)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: 28,
              child: Column(children: [
                Icon(_icon(events[i].kind),
                    size: 20, color: _color(events[i].kind)),
                if (i < events.length - 1)
                  Expanded(child: Container(width: 2, color: pal.outline)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(eventLabel(events[i].kind),
                          style: TextStyle(color: pal.text, fontSize: 14)),
                      Text(fmt.format(events[i].at),
                          style: TextStyle(color: pal.textMuted, fontSize: 12)),
                    ]),
              ),
            ),
          ]),
        ),
    ]);
  }

  static Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 12, fontWeight: FontWeight.bold)),
      );
}

/// আগে (রিপোর্টের ছবি) ও পরে (মেরামতের প্রমাণ) পাশাপাশি।
class BeforeAfterPhotos extends StatelessWidget {
  final HazardReport report;
  const BeforeAfterPhotos({super.key, required this.report});

  static bool hasAfter(HazardReport r) =>
      r.afterRepairPhotoPath != null || r.afterRepairPhotoUrl != null;

  @override
  Widget build(BuildContext context) {
    final r = report;
    Widget side(String label, String? path, String? url) => Expanded(
          child: Column(children: [
            ComplaintThumbnail(
                photoPath: path,
                photoUrl: url,
                fallbackIcon: r.typeIcon,
                size: 140,
                width: double.infinity),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ]),
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      side(tr.beforeLabel, r.photoPath, r.photoUrl),
      const SizedBox(width: 8),
      side(tr.afterLabel, r.afterRepairPhotoPath, r.afterRepairPhotoUrl),
    ]);
  }
}

/// রিপোর্টকারীর জন্য: "সত্যিই ঠিক হয়েছে?" হ্যাঁ / না (৭ দিনের মধ্যে)।
class FixQuestionCard extends StatelessWidget {
  final HazardReport report;
  const FixQuestionCard({super.key, required this.report});

  static bool shows(HazardReport r) =>
      canAnswerFix(r, authController.currentUser?.id, DateTime.now());

  void _afterAnswer(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    final sync = syncService;
    if (sync != null && sync.isOnline) sync.syncNow();
  }

  Future<void> _no(BuildContext context) async {
    final result = await showDialog<({String comment, String? photo})>(
      context: context,
      builder: (_) => _ReopenDialog(reportId: report.id),
    );
    if (result == null || !context.mounted) return;
    hazardStore.reopenFix(report, authController.currentUser!.id,
        comment: result.comment.isEmpty ? null : result.comment,
        photoPath: result.photo);
    _afterAnswer(context, tr.reopenedSnack);
  }

  @override
  Widget build(BuildContext context) {
    final r = report;
    final left = kFixVerdictWindow -
        DateTime.now().difference(r.resolvedAt ?? DateTime.now());
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pal.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.success.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.fixQuestion,
            style: TextStyle(
                color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(tr.fixQuestionBody(left.inDays + 1, num0(left.inDays + 1)),
            style: TextStyle(color: pal.textMuted, fontSize: 12)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () {
                  hazardStore.confirmFix(r, authController.currentUser!.id);
                  _afterAnswer(context, tr.thanksConfirming);
                },
                icon: const Icon(Icons.thumb_up_alt_rounded),
                label: Text(tr.yes),
                style: ElevatedButton.styleFrom(
                    backgroundColor: pal.success,
                    foregroundColor: pal.onPrimary),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () => _no(context),
                icon: Icon(Icons.thumb_down_alt_rounded, color: pal.danger),
                label: Text(tr.no, style: TextStyle(color: pal.danger)),
                style: OutlinedButton.styleFrom(
                    side: BorderSide(color: pal.danger)),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _ReopenDialog extends StatefulWidget {
  final String reportId;
  const _ReopenDialog({required this.reportId});

  @override
  State<_ReopenDialog> createState() => _ReopenDialogState();
}

class _ReopenDialogState extends State<_ReopenDialog> {
  final _comment = TextEditingController();
  String? _photo;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    try {
      final file = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: kPhotoMaxSide.toDouble(),
          maxHeight: kPhotoMaxSide.toDouble(),
          imageQuality: kPhotoJpegQuality);
      if (file == null) return;
      final path = await storeHazardPhotoFile(file.path,
          "${widget.reportId}-reopen-${DateTime.now().millisecondsSinceEpoch}");
      // মুখ ঝাপসা (মূলটি রাখা হয় না)
      await autoBlurFacesInPlace(path);
      if (mounted) setState(() => _photo = path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr.cameraError('$e'))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr.notFixedTitle, style: TextStyle(color: pal.text)),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: _comment,
            maxLines: 3,
            maxLength: kComplaintMaxLength,
            style: TextStyle(color: pal.text),
            decoration: InputDecoration(
              hintText: tr.notFixedHint,
              hintStyle: TextStyle(color: pal.textMuted, fontSize: 13),
            ),
          ),
          if (_photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(File(_photo!), height: 140, fit: BoxFit.cover),
            ),
          if (PlatformFeatures.camera)
            TextButton.icon(
              onPressed: _takePhoto,
              icon: const Icon(Icons.camera_alt_rounded),
              label:
                  Text(_photo == null ? tr.addPhotoOptional : tr.retakePhoto),
            ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(tr.cancel)),
        ElevatedButton(
          onPressed: () => Navigator.pop(
              context, (comment: _comment.text.trim(), photo: _photo)),
          style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.strongDanger,
              foregroundColor: pal.onStrong),
          child: Text(tr.reopen),
        ),
      ],
    );
  }
}
