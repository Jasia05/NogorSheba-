import 'dart:async';

import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../controllers/profile_controller.dart';
import '../services/account_security.dart';
import '../services/password_strength.dart';

String accountMessage(AppLocalizations l, Object error) => switch (error) {
      AccountIssue.unavailable => l.prUnavailable,
      AccountIssue.offline => l.prOffline,
      AccountIssue.throttled => l.authTooMany,
      AccountIssue.credentials => l.prWrong,
      AccountIssue.expired => l.prExpired,
      AccountIssue.policy => l.prPolicy,
      AccountIssue.disabled => l.authDisabled,
      _ => l.prFailed,
    };

class StrengthMeter extends StatelessWidget {
  final TextEditingController password;
  const StrengthMeter(this.password, {super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: password,
        builder: (context, value, _) {
          final l = context.l10n;
          final grade = strengthOf(value.text);
          final (label, color) = switch (grade) {
            PasswordStrength.weak => (l.prWeak, pal.danger),
            PasswordStrength.moderate => (l.prModerate, pal.warning),
            PasswordStrength.strong => (l.prStrong, pal.success),
          };
          return Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (value.text.isNotEmpty) ...[
                  LinearProgressIndicator(
                    value: (grade.index + 1) / 3,
                    color: color,
                    backgroundColor: pal.surfaceAlt,
                    borderRadius: Radii.pillAll,
                    semanticsLabel: label,
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
                ],
                Text(
                  l.prAdvice,
                  style: TextStyle(
                    color: pal.textMuted,
                    fontSize: TypeScale.caption,
                  ),
                ),
              ],
            ),
          );
        },
      );
}

class VerificationPanel extends StatefulWidget {
  final ProfileController profile;
  const VerificationPanel(this.profile, {super.key});
  @override
  State<VerificationPanel> createState() => _VerificationPanelState();
}

class _VerificationPanelState extends State<VerificationPanel> {
  Timer? timer;
  bool busy = false;
  String? message;
  ProfileController get profile => widget.profile;
  int get remaining => profile.security.seconds(profile.owner?.id ?? '');
  @override
  void initState() {
    super.initState();
    _tick();
  }

  void _tick() {
    timer?.cancel();
    if (remaining > 0) {
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!profile.active() || remaining == 0) t.cancel();
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _request(bool refresh) async {
    if (busy || !profile.active()) return;
    final id = profile.owner!.id;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (refresh) {
        await profile.security.refresh(id, profile.active);
      } else {
        await profile.security.send(id, profile.active);
      }
      if (!mounted || !profile.active()) return;
      _tick();
      if (!refresh) message = context.l10n.prSent;
    } catch (e) {
      if (mounted && profile.active()) {
        message = accountMessage(context.l10n, e);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final identity = profile.identity;
    if (identity == null || identity.email == null) return Text(l.prMissing);
    final verified = identity.verified;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              verified
                  ? Icons.verified_outlined
                  : Icons.mark_email_unread_outlined,
              color: verified ? pal.success : pal.primary,
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(verified ? l.prVerified : l.prOptional),
              ),
            ),
          ],
        ),
        if (!verified) ...[
          const SizedBox(height: Space.md),
          OutlinedButton(
            onPressed: busy || remaining > 0 ? null : () => _request(false),
            child: Text(
              remaining > 0
                  ? l.prSeconds(num0(remaining))
                  : profile.security.sent(identity.uid)
                      ? l.prResend
                      : l.prVerify,
              textAlign: TextAlign.center,
            ),
          ),
          TextButton(
            onPressed: busy ? null : () => _request(true),
            child: Text(l.prRefresh, textAlign: TextAlign.center),
          ),
          if (busy) const LinearProgressIndicator(),
          if (message != null)
            Semantics(liveRegion: true, child: Text(message!)),
        ],
      ],
    );
  }
}
