import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../config/platform_features.dart';
import '../../../models/user_role.dart';
import '../../../l10n/l10n.dart';
import '../../../state/auth_controller.dart';
import '../../../state/hazard_store.dart';
import '../controllers/profile_controller.dart';
import '../services/account_security.dart';
import '../services/profile_images.dart';
import '../services/profile_store.dart';
import '../widgets/profile_sections.dart';
import '../widgets/security_widgets.dart';
import 'password_forms.dart';

enum _Page { profile, edit, password }

class PersonalProfileScreen extends StatefulWidget {
  final AuthController auth;
  final AccountSecurity? security;
  final ProfileStore store;
  final HazardStore reports;
  const PersonalProfileScreen({
    super.key,
    required this.auth,
    required this.security,
    required this.store,
    required this.reports,
  });
  static Future<void> open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PersonalProfileScreen(
            auth: authController,
            security: accountSecurity,
            store: personalProfiles,
            reports: hazardStore,
          ),
        ),
      );
  @override
  State<PersonalProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends State<PersonalProfileScreen> {
  late final ProfileController? profile = widget.security == null
      ? null
      : ProfileController(widget.auth, widget.security!, widget.store);
  _Page page = _Page.profile;
  @override
  void dispose() {
    profile?.dispose();
    super.dispose();
  }

  void _show(_Page next, [String? message]) {
    FocusScope.of(context).unfocus();
    setState(() => page = next);
    if (message != null) _notice(message);
  }

  void _notice(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  Future<void> _picture(ImageSource? source) async {
    final p = profile!;
    try {
      final changed = await p.picture(source);
      if (mounted && changed && p.active()) _notice(context.l10n.prSaved);
    } catch (e) {
      if (!mounted || !p.active()) return;
      final l = context.l10n;
      _notice(switch (e) {
        PictureIssue.permission => l.prPermission,
        PictureIssue.invalid => l.prPhotoError,
        _ => l.prWriteError,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final l = context.l10n;
    Widget unavailable() => Scaffold(
          appBar: AppBar(title: Text(l.prTitle)),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Text(l.prUnavailable),
            ),
          ),
        );
    if (p == null) return unavailable();
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        if (!p.active()) return unavailable();
        final title = switch (page) {
          _Page.profile => l.prTitle,
          _Page.edit => l.prEdit,
          _Page.password => l.prChange,
        };
        return PopScope(
          canPop: page == _Page.profile,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && page != _Page.profile) _show(_Page.profile);
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(title),
              leading: page == _Page.profile
                  ? null
                  : BackButton(onPressed: () => _show(_Page.profile)),
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                key: ValueKey(page),
                padding: const EdgeInsets.all(Space.lg),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (p.loadFailed) ...[
                          Text(l.prLoadError),
                          TextButton(onPressed: p.load, child: Text(l.retry)),
                        ] else if (p.data == null)
                          const Center(child: CircularProgressIndicator())
                        else
                          switch (page) {
                            _Page.edit => EditProfileForm(
                                p,
                                () => _show(_Page.profile, l.prSaved),
                              ),
                            _Page.password => ChangePasswordForm(
                                p,
                                () => _show(_Page.profile, l.prChanged),
                              ),
                            _Page.profile => _content(p, l),
                          },
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _content(ProfileController p, AppLocalizations l) {
    final data = p.data!;
    final user = p.owner!;
    final account = p.identity!;
    final joined = account.joined;
    final photo = data.image;
    final profile = data.profile;
    final role = user.isOfficer ? l.authTabOfficer : l.authTabCitizen;
    final placeholder = Icon(
      Icons.person_rounded,
      size: Sizes.iconXl,
      color: pal.primary,
    );
    Widget action(String title, IconData icon, ImageSource? source) =>
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: pal.text),
          onPressed: p.busy ? null : () => _picture(source),
          icon: Icon(icon),
          label: Text(title),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(Space.lg),
          margin: const EdgeInsets.only(bottom: Space.lg),
          decoration: BoxDecoration(
            color: pal.tint(pal.primary),
            borderRadius: Radii.xlAll,
          ),
          child: Column(
            children: [
              Semantics(
                image: true,
                label: l.prAvatar,
                child: ClipOval(
                  child: Container(
                    width: 104,
                    height: 104,
                    color: pal.surface,
                    child: photo == null
                        ? placeholder
                        : Image.memory(
                            photo,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                            errorBuilder: (_, __, ___) => placeholder,
                          ),
                  ),
                ),
              ),
              const SizedBox(height: Space.md),
              Text(
                p.fullName.isEmpty ? role : p.fullName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: TypeScale.headline,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (profile.avatar != null && photo == null)
                Text(l.prPhotoMissing),
              if (data.cleanupPending) Text(l.prCleanup),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  if (PlatformFeatures.camera)
                    action(
                      l.prCamera,
                      Icons.photo_camera_outlined,
                      ImageSource.camera,
                    ),
                  action(
                    l.prGallery,
                    Icons.photo_library_outlined,
                    ImageSource.gallery,
                  ),
                  if (profile.avatar != null)
                    action(l.prRemove, Icons.delete_outline, null),
                ],
              ),
              if (p.busy) const LinearProgressIndicator(),
              const SizedBox(height: Space.sm),
              FilledButton.icon(
                onPressed: p.busy ? null : () => _show(_Page.edit),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l.prEdit),
              ),
            ],
          ),
        ),
        ProfileSection(Icons.badge_outlined, l.prIdentity, [
          Fact(l.fieldEmail, account.email ?? l.prMissing),
          Fact(l.prRole, role),
          if (user.isOfficer)
            Fact(l.fieldAuthority, user.authority?.fullName ?? l.prMissing),
          Fact(
            l.prJoined,
            joined == null
                ? l.prMissing
                : dateFmt('d MMMM y').format(joined.toLocal()),
          ),
        ]),
        ProfileSection(Icons.contact_phone_outlined, l.prContact, [
          Fact(l.prPhone, profile.phone.isEmpty ? l.prEmpty : profile.phone),
          Fact(
            l.prAddress,
            profile.address.isEmpty ? l.prEmpty : profile.address,
          ),
          Text(
            l.prLocal,
            style: TextStyle(color: pal.textMuted, fontSize: TypeScale.caption),
          ),
        ]),
        ProfileSection(Icons.shield_outlined, l.prSecurity, [
          VerificationPanel(p),
          const Divider(height: Space.xl),
          OutlinedButton.icon(
            onPressed: account.email == null || p.busy
                ? null
                : () => _show(_Page.password),
            icon: const Icon(Icons.lock_outline),
            label: Text(l.prChange),
          ),
        ]),
        ActivitySection(user.id, widget.reports),
      ],
    );
  }
}
