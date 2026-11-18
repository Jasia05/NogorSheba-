import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../config/design_tokens.dart';
import '../../l10n/l10n.dart';

/// একটি ধাপের অবস্থা।
enum TimelineStepState { done, current, upcoming, failed }

class TimelineStep {
  final String title;

  /// তারিখ/সময় বা ছোট বিবরণ।
  final String? subtitle;

  /// ধাপের নিচে বাড়তি অংশ (কর্মকর্তার মন্তব্য, ছবি)।
  final Widget? detail;
  final TimelineStepState state;

  /// ধাপের রঙ (ডিফল্ট: প্রধান রঙ; ব্যর্থ ধাপ ধূসর)।
  final Color? color;

  const TimelineStep(
      {required this.title,
      this.subtitle,
      this.detail,
      this.state = TimelineStepState.done,
      this.color});
}

/// উপর থেকে নিচে ধাপের সময়রেখা (অর্ডার ট্র্যাকিংয়ের মতো):
/// সম্পন্ন ধাপে টিক, এখনকার ধাপে ভরা বৃত্ত, বাকিগুলো ফাঁকা।
class StepTimeline extends StatelessWidget {
  final List<TimelineStep> steps;
  const StepTimeline({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          _StepRow(
              step: steps[i],
              last: i == steps.length - 1,
              nextReached: i + 1 < steps.length &&
                  steps[i + 1].state != TimelineStepState.upcoming),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  final TimelineStep step;
  final bool last, nextReached;
  const _StepRow(
      {required this.step, required this.last, required this.nextReached});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final upcoming = step.state == TimelineStepState.upcoming;
    final color = switch (step.state) {
      TimelineStepState.failed => pal.rejected,
      TimelineStepState.upcoming => pal.textMuted,
      _ => step.color ?? pal.primary,
    };
    final stateWord = switch (step.state) {
      TimelineStepState.done => tr.stepDone,
      TimelineStepState.current => tr.stepCurrent,
      TimelineStepState.upcoming => tr.stepUpcoming,
      TimelineStepState.failed => tr.statusRejected,
    };
    final indicator = Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (step.state) {
          TimelineStepState.done || TimelineStepState.failed => color,
          TimelineStepState.current => pal.tint(color, 0.18),
          TimelineStepState.upcoming => Colors.transparent,
        },
        border: Border.all(color: color, width: 2),
      ),
      child: switch (step.state) {
        TimelineStepState.done =>
          Icon(Icons.check_rounded, size: 18, color: pal.bg),
        TimelineStepState.failed =>
          Icon(Icons.close_rounded, size: 18, color: pal.bg),
        TimelineStepState.current => Center(
            child: Container(
                width: 12,
                height: 12,
                decoration:
                    BoxDecoration(shape: BoxShape.circle, color: color))),
        TimelineStepState.upcoming => null,
      },
    );
    return Semantics(
      container: true,
      label: [step.title, stateWord, if (step.subtitle != null) step.subtitle]
          .join(', '),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 28,
                child: Column(children: [
                  indicator,
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 3,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        decoration: BoxDecoration(
                          color: nextReached ? color : pal.outline,
                          borderRadius: Radii.pillAll,
                        ),
                      ),
                    ),
                ]),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 0 : Space.lg, top: 2),
                child: ExcludeSemantics(
                  excluding: step.detail == null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step.title,
                          style: text.titleSmall?.copyWith(
                              color: upcoming ? pal.textMuted : pal.text)),
                      if (step.subtitle != null)
                        Text(step.subtitle!, style: text.labelSmall),
                      if (step.detail != null) ...[
                        const SizedBox(height: Space.sm),
                        step.detail!,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
