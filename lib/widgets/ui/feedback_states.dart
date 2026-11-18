import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../config/design_tokens.dart';
import '../../l10n/l10n.dart';
import 'buttons.dart';

/// কিছু নেই (খালি তালিকা): বড় আইকন, শিরোনাম, সহজ ব্যাখ্যা, আর পরের কাজের বোতাম।
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => _StateLayout(
        icon: icon,
        color: pal.primary,
        title: title,
        message: message,
        action: actionLabel != null && onAction != null
            ? AppButton.primary(
                label: actionLabel!,
                icon: actionIcon,
                onPressed: onAction,
                expand: false)
            : null,
      );
}

/// সমস্যা হয়েছে: কী হয়েছে সহজ ভাষায়, আর "আবার চেষ্টা করুন"।
class ErrorState extends StatelessWidget {
  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  const ErrorState({super.key, this.title, this.message, this.onRetry});

  @override
  Widget build(BuildContext context) => _StateLayout(
        icon: Icons.error_outline_rounded,
        color: pal.urgent,
        title: title ?? tr.errorTitle,
        message: message,
        action: onRetry == null
            ? null
            : AppButton.secondary(
                label: tr.retry,
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
                expand: false),
      );
}

class _StateLayout extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? message;
  final Widget? action;

  const _StateLayout(
      {required this.icon,
      required this.color,
      required this.title,
      this.message,
      this.action});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 88,
              height: 88,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: pal.tint(color)),
              child: Icon(icon, size: Sizes.iconXl - 4, color: color),
            ),
          ),
          const SizedBox(height: Space.lg),
          Text(title, textAlign: TextAlign.center, style: text.titleMedium),
          if (message != null) ...[
            const SizedBox(height: Space.sm),
            Text(message!,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: pal.textMuted)),
          ],
          if (action != null) ...[
            const SizedBox(height: Space.xl),
            action!,
          ],
        ],
      ),
    );
  }
}

/// লোড হওয়ার সময় আসল লেআউটের মতো ধূসর ঘর (ধীরে জ্বলে-নেভে;
/// "কম অ্যানিমেশন" চালু থাকলে স্থির)।
class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const SkeletonBox(
      {super.key,
      this.width,
      this.height = 16,
      this.borderRadius = Radii.smAll});

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _pulse
        ..stop()
        ..value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.45, end: 1.0).animate(_pulse),
      child: Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
            color: pal.surfaceAlt, borderRadius: widget.borderRadius),
      ),
    );
  }
}

/// রিপোর্ট কার্ডের আকারের লোডিং ঘর।
class ReportCardSkeleton extends StatelessWidget {
  const ReportCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(
      margin: EdgeInsets.only(bottom: Space.md),
      child: Padding(
        padding: EdgeInsets.all(Space.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox(
                width: Sizes.thumb,
                height: Sizes.thumb,
                borderRadius: Radii.mdAll),
            SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 160, height: 18),
                  SizedBox(height: Space.sm),
                  SkeletonBox(height: 14),
                  SizedBox(height: Space.sm),
                  SkeletonBox(width: 110, height: 14),
                  SizedBox(height: Space.md),
                  SkeletonBox(
                      width: 120, height: 28, borderRadius: Radii.pillAll),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// কয়েকটি কার্ডের লোডিং তালিকা; স্ক্রিন রিডার "লোড হচ্ছে…" শোনে।
class LoadingSkeleton extends StatelessWidget {
  final int count;
  const LoadingSkeleton({super.key, this.count = 3});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tr.loadingLabel,
      liveRegion: true,
      excludeSemantics: true,
      child: Column(
        children: [for (var i = 0; i < count; i++) const ReportCardSkeleton()],
      ),
    );
  }
}
