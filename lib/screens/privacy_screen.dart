import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../config/app_constants.dart';
import '../l10n/l10n.dart';
import '../models/user_role.dart';
import '../features/profile/services/account_security.dart';
import '../features/profile/services/profile_store.dart';
import '../services/account_deletion.dart';
import '../services/firebase_privacy_backend.dart';
import '../services/sync_service.dart';
import '../state/app_settings.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import '../state/recent_detections_store.dart';
import '../config/app_theme.dart';

/// গোপনীয়তা: কী সংগ্রহ করা হয়, কেন, কে দেখে, কতদিন থাকে; AI-র জন্য সম্মতি;
/// "আমার অ্যাকাউন্ট ও তথ্য মুছুন"।
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const PrivacyScreen()));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isCitizen = authController.currentUser?.role == UserRole.citizen;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.privacyTitle),
      ),
      body: ListenableBuilder(
        listenable: appSettings,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _section(Icons.inventory_2_rounded, l.privCollectTitle,
                l.privCollectBody),
            _section(Icons.help_outline_rounded, l.privWhyTitle, l.privWhyBody),
            _section(Icons.visibility_rounded, l.privWhoTitle, l.privWhoBody),
            _section(Icons.schedule_rounded, l.privHowLongTitle,
                l.privHowLongBody(num0(kRecentDetectionRetention.inDays))),
            _card(
              icon: Icons.smart_toy_outlined,
              title: l.privAiTitle,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: appSettings.aiTrainingConsent,
                onChanged: appSettings.setAiTrainingConsent,
                title: Text(l.privAiToggle,
                    style: TextStyle(color: pal.text, fontSize: 15)),
                subtitle: Text(l.privAiToggleSub,
                    style: TextStyle(color: pal.textMuted, fontSize: 13)),
              ),
            ),
            _card(
              icon: Icons.delete_forever_rounded,
              iconColor: pal.danger,
              title: l.privDeleteTitle,
              child: isCitizen
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.privDeleteBody, style: _body),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => _confirmDelete(context),
                          icon: Icon(Icons.delete_forever_rounded,
                              color: pal.danger),
                          label: Text(l.privDeleteButton,
                              style: TextStyle(color: pal.danger)),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                              side: BorderSide(color: pal.danger)),
                        ),
                      ],
                    )
                  : Text(l.privOfficerNote, style: _body),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final l = context.l10n;
    if (!(syncService?.isOnline ?? false)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.privDeleteOffline)));
      return;
    }
    final owner = authController.currentUser;
    if (owner == null) return;
    bool sameOwner() =>
        identical(owner, authController.currentUser) &&
        accountSecurity?.backend.current?.uid == owner.id;
    final password = await showDialog<String>(
        context: context, builder: (_) => const _DeleteDialog());
    if (password == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    messenger.showSnackBar(SnackBar(content: Text(l.privDeleting)));
    try {
      var cleaned = true;
      await deleteAccountAndData(
        backend: FirebasePrivacyBackend(),
        store: hazardStore,
        uid: owner.id,
        sameOwner: sameOwner,
        password: password,
        recent: recentDetections,
        afterAuthDeletion: (uid) async {
          cleaned = await personalProfiles.erase(uid);
        },
      );
      await syncService?.resetPullCursor();
      navigator.popUntil((r) => r.isFirst);
      await authController.logout();
      messenger.showSnackBar(SnackBar(
          content: Text(cleaned ? tr.privDeleted : tr.prDeleteWarning)));
    } on DeletionSessionChanged {
      messenger.showSnackBar(SnackBar(content: Text(tr.prUnavailable)));
    } on FirebaseAuthException catch (e) {
      messenger.showSnackBar(SnackBar(
          content: Text(l.privDeleteFailed(
              e.code == 'wrong-password' || e.code == 'invalid-credential'
                  ? l.authInvalidCredentials
                  : e.code))));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(l.privDeleteFailed('$e'))));
    }
  }

  static TextStyle get _body => TextStyle(color: pal.textMuted, fontSize: 14);

  Widget _section(IconData icon, String title, String body) =>
      _card(icon: icon, title: title, child: Text(body, style: _body));

  Widget _card(
          {required IconData icon,
          required String title,
          required Widget child,
          Color? iconColor}) =>
      // Material (রঙিন Container নয়) — ভেতরের SwitchListTile-এর ripple দেখাতে
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Material(
          color: pal.surface,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, color: iconColor ?? pal.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          color: pal.text,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
              ]),
              const SizedBox(height: 10),
              child,
            ]),
          ),
        ),
      );
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.privDeleteConfirmTitle, style: TextStyle(color: pal.text)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(l.privDeleteConfirmBody, style: TextStyle(color: pal.textMuted)),
        TextField(
          controller: _password,
          obscureText: true,
          autofocus: true,
          style: TextStyle(color: pal.text),
          decoration: InputDecoration(labelText: l.fieldPassword),
          onChanged: (_) => setState(() {}),
        ),
      ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        ElevatedButton(
          onPressed: _password.text.length < 6
              ? null
              : () => Navigator.pop(context, _password.text),
          style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.strongDanger,
              foregroundColor: pal.onStrong),
          child: Text(l.privDeleteGo),
        ),
      ],
    );
  }
}
