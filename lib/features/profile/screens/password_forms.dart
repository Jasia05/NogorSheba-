import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../state/auth_controller.dart';
import '../controllers/profile_controller.dart';
import '../services/account_security.dart';
import '../widgets/security_widgets.dart';

class ForgotPasswordLink extends StatelessWidget {
  final TextEditingController email;
  const ForgotPasswordLink(this.email, {super.key});
  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ForgotPasswordScreen(email.text, accountSecurity),
          ),
        ),
        child: Text(context.l10n.prForgot),
      );
}

class ForgotPasswordScreen extends StatefulWidget {
  final String initial;
  final AccountSecurity? security;
  const ForgotPasswordScreen(this.initial, this.security, {super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotState();
}

class _ForgotState extends State<ForgotPasswordScreen> {
  final form = GlobalKey<FormState>();
  late final email = TextEditingController(text: widget.initial);
  bool busy = false, sent = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (busy || sent || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (widget.security == null) throw AccountIssue.unavailable;
      await widget.security!.reset(email.text);
      if (mounted) {
        email.clear();
        sent = true;
      }
    } catch (e) {
      if (mounted) error = accountMessage(context.l10n, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.prForgot)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      sent ? Icons.mark_email_read_outlined : Icons.lock_reset,
                      size: Sizes.iconXl,
                      color: pal.primary,
                    ),
                    const SizedBox(height: Space.lg),
                    Semantics(
                      liveRegion: true,
                      child: Text(sent ? l.prResetDone : l.prResetHelp),
                    ),
                    const SizedBox(height: Space.lg),
                    if (!sent) ...[
                      TextFormField(
                        controller: email,
                        enabled: !busy,
                        keyboardType: TextInputType.emailAddress,
                        validator: AuthController.validateCitizenEmail,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: l.fieldEmail,
                          errorMaxLines: 4,
                        ),
                      ),
                      const SizedBox(height: Space.md),
                      if (error != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            error!,
                            style: TextStyle(color: pal.danger),
                          ),
                        ),
                      FilledButton(
                        onPressed: busy ? null : _submit,
                        child: Text(l.prReset),
                      ),
                      if (busy) const LinearProgressIndicator(),
                    ],
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l.prReturn),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChangePasswordForm extends StatefulWidget {
  final ProfileController profile;
  final VoidCallback done;
  const ChangePasswordForm(this.profile, this.done, {super.key});
  @override
  State<ChangePasswordForm> createState() => _ChangeState();
}

class _ChangeState extends State<ChangePasswordForm> {
  final form = GlobalKey<FormState>();
  final fields = List.generate(3, (_) => TextEditingController());
  final hidden = [true, true, true];
  bool busy = false;
  String? error;
  @override
  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final p = widget.profile;
    if (busy || !p.active() || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await p.security.change(
        p.owner!.id,
        () => mounted && p.active(),
        fields[0].text,
        fields[1].text,
      );
      if (mounted && p.active()) widget.done();
    } catch (e) {
      if (mounted && p.active()) error = accountMessage(context.l10n, e);
    } finally {
      if (mounted) {
        for (final f in fields) {
          f.clear();
        }
        setState(() {
          busy = false;
          hidden.fillRange(0, 3, true);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = [l.prCurrent, l.prNew, l.prConfirm];
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 3; i++) ...[
            TextFormField(
              controller: fields[i],
              enabled: !busy,
              obscureText: hidden[i],
              autocorrect: false,
              enableSuggestions: false,
              textInputAction:
                  i == 2 ? TextInputAction.done : TextInputAction.next,
              decoration: InputDecoration(
                labelText: labels[i],
                errorMaxLines: 5,
                suffixIcon: IconButton(
                  tooltip: hidden[i] ? l.showPassword : l.hidePassword,
                  onPressed: () => setState(() => hidden[i] = !hidden[i]),
                  icon: Icon(
                    hidden[i]
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => switch (i) {
                0 => value == null || value.isEmpty ? l.prRequired : null,
                1 => AuthController.validatePassword(value),
                _ => value != fields[1].text ? l.prMismatch : null,
              },
            ),
            if (i == 1) StrengthMeter(fields[1]),
            const SizedBox(height: Space.lg),
          ],
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(error!, style: TextStyle(color: pal.danger)),
            ),
          FilledButton(
            onPressed: busy ? null : _submit,
            child: Text(l.prChange),
          ),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
