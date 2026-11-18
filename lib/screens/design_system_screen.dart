import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../l10n/l10n.dart';
import '../models/hazard_model.dart';
import '../widgets/ui/ui.dart';

/// ডিজাইন সিস্টেমের সব অংশ এক পাতায় (ডেভেলপার টুল: সেটিংসে "সংস্করণ" ৭ বার চাপলে)।
/// দুই থিম ও দুই ভাষায় দেখে মিলিয়ে নেওয়ার জন্য; golden screenshot-ও এই পাতার।
class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const DesignSystemScreen()));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime(2026, 11, 18, 10, 30);
    final sample = HazardReport(
      id: 'DS-1',
      type: HazardType.openManhole,
      severity: 4,
      confidence: 0.91,
      latitude: 23.8069,
      longitude: 90.3687,
      timestamp: now,
      status: ComplaintStatus.inProgress,
      address: tr.dsSampleAddress,
    );
    final date = dateFmt('d MMM, h:mm a');

    Widget section(String title, List<Widget> children) => Padding(
          padding: const EdgeInsets.only(top: Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                  header: true, child: Text(title, style: text.titleLarge)),
              const SizedBox(height: Space.md),
              ...children,
            ],
          ),
        );

    Widget sizeRow(double size, TextStyle? style, String sample) => Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                  width: 36,
                  child: Text(num0(size.round()), style: text.labelSmall)),
              Expanded(child: Text(sample, style: style)),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(tr.dsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xxxl),
        children: [
          section(tr.dsTypography, [
            sizeRow(TypeScale.display, text.displaySmall, tr.navReport),
            sizeRow(TypeScale.headline, text.headlineSmall, tr.dsSampleTitle),
            sizeRow(TypeScale.titleLg, text.titleLarge, tr.dsSampleTitle),
            sizeRow(TypeScale.title, text.titleMedium, tr.dsSampleTitle),
            sizeRow(TypeScale.body, text.bodyMedium, tr.dsSampleBody),
            sizeRow(TypeScale.body, text.bodySmall, tr.dsSampleCaption),
            sizeRow(TypeScale.caption, text.labelSmall, tr.dsSampleCaption),
          ]),
          section(tr.dsColors, [
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              StatusChip.tone(tone: StatusTone.urgent, label: tr.toneUrgent),
              StatusChip.tone(
                  tone: StatusTone.pending, label: tr.statusPendingShort),
              StatusChip.tone(
                  tone: StatusTone.inProgress, label: tr.statusInProgressShort),
              StatusChip.tone(
                  tone: StatusTone.resolved, label: tr.statusRepairedCitizen),
              StatusChip.tone(
                  tone: StatusTone.rejected, label: tr.statusRejected),
              StatusChip.tone(
                  tone: StatusTone.pending,
                  label: tr.statusReopened,
                  icon: Icons.replay_rounded),
            ]),
            const SizedBox(height: Space.md),
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              for (final (tone, label) in [
                (StatusTone.urgent, tr.toneUrgent),
                (StatusTone.pending, tr.statusPendingShort),
                (StatusTone.inProgress, tr.statusInProgressShort),
                (StatusTone.resolved, tr.statusRepairedCitizen),
                (StatusTone.rejected, tr.statusRejected),
              ])
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: Space.md, vertical: Space.sm),
                  decoration: BoxDecoration(
                      color: tone.strong, borderRadius: Radii.mdAll),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(tone.icon, color: pal.onStrong, size: Sizes.iconSm),
                    const SizedBox(width: Space.xs + 2),
                    Text(label,
                        style: TextStyle(
                            color: pal.onStrong, fontWeight: FontWeight.w600)),
                  ]),
                ),
            ]),
          ]),
          section(tr.dsButtons, [
            AppButton.primary(
                label: tr.submit,
                icon: Icons.send_rounded,
                large: true,
                onPressed: () {}),
            const SizedBox(height: Space.md),
            AppButton.secondary(
                label: tr.retakePhoto,
                icon: Icons.photo_camera_rounded,
                onPressed: () {}),
            const SizedBox(height: Space.md),
            Row(children: [
              Expanded(
                  child: AppButton.primary(
                      label: tr.submitting, loading: true, onPressed: () {})),
              const SizedBox(width: Space.md),
              Expanded(
                  child: AppButton.primary(
                      label: tr.submit,
                      icon: Icons.send_rounded,
                      onPressed: null)),
            ]),
          ]),
          section(tr.dsStatus, [
            Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
              for (final s in ComplaintStatus.values)
                StatusChip(status: s, citizenView: true),
            ]),
            const SizedBox(height: Space.md),
            Wrap(spacing: Space.lg, runSpacing: Space.sm, children: [
              for (var s = 0; s <= 5; s++) SeverityBadge(severity: s),
            ]),
          ]),
          section(tr.dsCards, [
            ReportCard(report: sample, onTap: () {}),
          ]),
          section(tr.dsTimeline, [
            StepTimeline(steps: [
              TimelineStep(
                  title: tr.evSubmitted,
                  subtitle: date.format(now.subtract(const Duration(days: 3)))),
              TimelineStep(
                  title: tr.evAccepted,
                  subtitle: date.format(now.subtract(const Duration(days: 2)))),
              TimelineStep(
                  title: tr.statusInProgressCitizen,
                  subtitle: date.format(now),
                  state: TimelineStepState.current),
              TimelineStep(
                  title: tr.statusRepairedCitizen,
                  state: TimelineStepState.upcoming),
            ]),
            const SizedBox(height: Space.lg),
            StepTimeline(steps: [
              TimelineStep(
                  title: tr.evSubmitted,
                  subtitle: date.format(now.subtract(const Duration(days: 1)))),
              TimelineStep(
                  title: tr.statusRejected,
                  subtitle: date.format(now),
                  state: TimelineStepState.failed),
            ]),
          ]),
          section(tr.dsStates, [
            Card(
              child: EmptyState(
                icon: Icons.inbox_rounded,
                title: tr.emptyComplaintsTitle,
                message: tr.emptyComplaintsBody,
                actionLabel: tr.navReport,
                actionIcon: Icons.add_rounded,
                onAction: () {},
              ),
            ),
            Card(
              child: ErrorState(message: tr.errorBodyNetwork, onRetry: () {}),
            ),
            const LoadingSkeleton(count: 2),
          ]),
        ],
      ),
    );
  }
}
