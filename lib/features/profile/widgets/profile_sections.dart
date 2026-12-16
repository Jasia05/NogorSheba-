import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../state/hazard_store.dart';
import '../controllers/profile_controller.dart';
import '../models/personal_profile.dart';
import '../services/personal_activity.dart';

class ProfileSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Widget> body;
  const ProfileSection(this.icon, this.title, this.body, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(Space.lg),
        margin: const EdgeInsets.only(bottom: Space.lg),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: pal.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: pal.primary),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: TypeScale.title,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            ...body,
          ],
        ),
      );
}

class Fact extends StatelessWidget {
  final String label, value;
  const Fact(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Space.sm),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                    color: pal.textMuted, fontSize: TypeScale.caption),
              ),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
}

class ActivitySection extends StatelessWidget {
  final String uid;
  final HazardStore store;
  const ActivitySection(this.uid, this.store, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final l = context.l10n;
          final stats = PersonalActivity(uid, store.all);
          Widget metric(String title, int count) => Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.xs),
                child: MergeSemantics(
                  child: Row(
                    children: [
                      Expanded(child: Text(title)),
                      const SizedBox(width: Space.md),
                      Text(
                        num0(count),
                        style: TextStyle(
                          color: pal.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: TypeScale.title,
                        ),
                      ),
                    ],
                  ),
                ),
              );
          return ProfileSection(Icons.insights_rounded, l.prActivity, [
            Text(l.prScope, style: TextStyle(color: pal.textMuted)),
            const SizedBox(height: Space.sm),
            if (stats.authored + stats.supported + stats.witnessed == 0)
              Text(l.prNone),
            metric(l.prAuthored, stats.authored),
            metric(l.statusPendingShort, stats.pending),
            metric(l.statusInProgressShort, stats.inProgress),
            metric(l.statusRepairedShort, stats.repaired),
            metric(l.prPending, stats.waiting),
            metric(l.prFailedSync, stats.failed),
            if (stats.accepted > 0) metric(l.prAccepted, stats.accepted),
            if (stats.assessed > 0) metric(l.prAI, stats.assessed),
            if (stats.confirmed > 0) metric(l.prConfirmed, stats.confirmed),
            const Divider(),
            Text(
              l.prContribution,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            metric(l.prSupported, stats.supported),
            metric(l.prWitnessed, stats.witnessed),
          ]);
        },
      );
}

class EditProfileForm extends StatefulWidget {
  final ProfileController profile;
  final VoidCallback done;
  const EditProfileForm(this.profile, this.done, {super.key});
  @override
  State<EditProfileForm> createState() => _EditState();
}

class _EditState extends State<EditProfileForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.profile.fullName);
  late final phone = TextEditingController(
    text: widget.profile.data?.profile.phone,
  );
  late final address = TextEditingController(
    text: widget.profile.data?.profile.address,
  );
  bool failed = false;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    try {
      final saved = await widget.profile.edit(
        name.text,
        phone.text,
        address.text,
      );
      if (saved && mounted) widget.done();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final busy = widget.profile.busy;
    return Form(
      key: form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.prLocal),
          const SizedBox(height: Space.lg),
          TextFormField(
            controller: name,
            enabled: !busy,
            maxLength: 100,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l.fieldFullName,
              errorMaxLines: 4,
            ),
            validator: (v) => (v ?? '').trim().isEmpty ? l.prNameError : null,
          ),
          const SizedBox(height: Space.md),
          TextFormField(
            controller: phone,
            enabled: !busy,
            maxLength: 32,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l.prPhone, errorMaxLines: 4),
            validator: (v) =>
                PersonalProfile.validPhone(v ?? '') ? null : l.prPhoneError,
          ),
          const SizedBox(height: Space.md),
          TextFormField(
            controller: address,
            enabled: !busy,
            minLines: 2,
            maxLines: 5,
            maxLength: 320,
            keyboardType: TextInputType.streetAddress,
            decoration: InputDecoration(labelText: l.prAddress),
          ),
          const SizedBox(height: Space.md),
          if (failed)
            Semantics(
              liveRegion: true,
              child: Text(l.prWriteError, style: TextStyle(color: pal.danger)),
            ),
          FilledButton(onPressed: busy ? null : _save, child: Text(l.prSave)),
          if (busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}
