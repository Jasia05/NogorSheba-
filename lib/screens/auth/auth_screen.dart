import 'package:flutter/material.dart';

import '../../features/profile/screens/password_forms.dart';
import '../../features/profile/widgets/security_widgets.dart';
import '../../models/user_role.dart';
import '../../l10n/l10n.dart';
import '../../state/auth_controller.dart';
import '../../config/app_theme.dart';
import '../../widgets/backend_status_banner.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/language_toggle.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final room = MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              if (room > 320)
                const Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: LanguageToggle(),
                  ),
                ),
              if (room > 500) ...[
                const BrandLogo(size: 64),
                const SizedBox(height: 10),
                Text(
                  l.appTitle,
                  style: TextStyle(
                      color: pal.text, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  l.authTagline,
                  style: TextStyle(color: pal.textMuted, fontSize: 14),
                ),
                const SizedBox(height: 20),
              ],
              // সার্ভারে যুক্ত না হলে কারণ ও "আবার চেষ্টা করুন"
              const BackendStatusBanner(),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: pal.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: TabBar(
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: pal.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  labelColor: pal.onPrimary,
                  unselectedLabelColor: pal.textMuted,
                  labelStyle: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                  tabs: [
                    Tab(
                        icon: const Icon(Icons.person_rounded, size: 20),
                        text: l.authTabCitizen),
                    Tab(
                        icon:
                            const Icon(Icons.account_balance_rounded, size: 20),
                        text: l.authTabOfficer),
                  ],
                ),
              ),
              const Expanded(
                child: TabBarView(
                  children: [_CitizenAuthForm(), _OfficerLoginForm()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    labelStyle: TextStyle(color: pal.textMuted, fontSize: 14),
    prefixIcon: Icon(icon, color: pal.primary, size: 20),
    filled: true,
    fillColor: pal.surface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );
}

Widget _submitButton({
  required String label,
  required bool busy,
  required VoidCallback onPressed,
}) {
  return SizedBox(
    width: double.infinity,
    child: ElevatedButton(
      onPressed: busy ? null : onPressed,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: pal.primary,
        foregroundColor: pal.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: busy
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: pal.onPrimary))
          : Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    ),
  );
}

Widget _infoHint(String text) {
  return Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: pal.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        Icon(Icons.info_outline, color: pal.primary, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child:
              Text(text, style: TextStyle(color: pal.textMuted, fontSize: 13)),
        ),
      ],
    ),
  );
}

void _showError(BuildContext context, Object e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
        content: Text(e.toString()), backgroundColor: AppPalette.strongDanger),
  );
}

// ─────────────────────────── Citizen ───────────────────────────

class _CitizenAuthForm extends StatefulWidget {
  const _CitizenAuthForm();

  @override
  State<_CitizenAuthForm> createState() => _CitizenAuthFormState();
}

class _CitizenAuthFormState extends State<_CitizenAuthForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _idController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignup = false;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      if (_isSignup) {
        await authController.signupCitizen(
            _nameController.text, _idController.text, _passwordController.text);
      } else {
        await authController.loginCitizen(
            _idController.text, _passwordController.text);
      }
    } on AuthException catch (e) {
      if (mounted) _showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isSignup ? l.authCreateCitizen : l.authCitizenLogin,
              style: TextStyle(
                  color: pal.text, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_isSignup) ...[
              TextFormField(
                controller: _nameController,
                style: TextStyle(color: pal.text),
                decoration:
                    _fieldDecoration(l.fieldFullName, Icons.badge_outlined),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _idController,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: pal.text),
              decoration:
                  _fieldDecoration(l.fieldEmail, Icons.alternate_email_rounded),
              validator: AuthController.validateCitizenEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscure,
              style: TextStyle(color: pal.text),
              decoration: _fieldDecoration(l.fieldPassword, Icons.lock_outline)
                  .copyWith(
                suffixIcon: IconButton(
                  tooltip: _obscure ? l.showPassword : l.hidePassword,
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off,
                      color: pal.textMuted),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: AuthController.validatePassword,
              onFieldSubmitted: (_) => _submit(),
            ),
            if (_isSignup) StrengthMeter(_passwordController),
            const SizedBox(height: 20),
            _submitButton(
              label: _isSignup ? l.signUp : l.logIn,
              busy: _busy,
              onPressed: _submit,
            ),
            TextButton(
              onPressed: () => setState(() => _isSignup = !_isSignup),
              child: Text(
                _isSignup ? l.authHaveAccount : l.authNewUser,
                style: TextStyle(color: pal.primary),
              ),
            ),
            if (!_isSignup) ForgotPasswordLink(_idController),
            const SizedBox(height: 8),
            _infoHint(_isSignup ? l.authSignupNeedsNet : l.authLoginNeedsNet),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────── Officer ───────────────────────────

class _OfficerLoginForm extends StatefulWidget {
  const _OfficerLoginForm();

  @override
  State<_OfficerLoginForm> createState() => _OfficerLoginFormState();
}

class _OfficerLoginFormState extends State<_OfficerLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  MunicipalityAuthority? _authority;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await authController.loginOfficer(
          _emailController.text, _passwordController.text, _authority!);
    } on AuthException catch (e) {
      if (mounted) _showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.authOfficerLoginTitle,
              style: TextStyle(
                  color: pal.text, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<MunicipalityAuthority>(
              initialValue: _authority,
              isExpanded: true,
              dropdownColor: pal.surface,
              style: TextStyle(color: pal.text, fontSize: 13),
              decoration: _fieldDecoration(
                  l.fieldAuthority, Icons.account_balance_outlined),
              items: MunicipalityAuthority.values
                  .map((a) => DropdownMenuItem(
                        value: a,
                        child:
                            Text(a.fullName, overflow: TextOverflow.ellipsis),
                      ))
                  .toList(),
              onChanged: (a) => setState(() => _authority = a),
              validator: (a) => a == null ? l.vSelectAuthority : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: pal.text),
              decoration:
                  _fieldDecoration(l.fieldOfficialEmail, Icons.work_outline),
              validator: AuthController.validateOfficialEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscure,
              style: TextStyle(color: pal.text),
              decoration: _fieldDecoration(l.fieldPassword, Icons.lock_outline)
                  .copyWith(
                suffixIcon: IconButton(
                  tooltip: _obscure ? l.showPassword : l.hidePassword,
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off,
                      color: pal.textMuted),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: AuthController.validatePassword,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            _submitButton(
              label: l.officerLoginButton,
              busy: _busy,
              onPressed: _submit,
            ),
            ForgotPasswordLink(_emailController),
            const SizedBox(height: 16),
            _infoHint(l.officerAccountsNote),
          ],
        ),
      ),
    );
  }
}
