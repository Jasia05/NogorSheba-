import '../features/offline/widgets/freshness.dart';
import 'package:flutter/material.dart';

import '../features/profile/screens/personal_profile_screen.dart';
import '../features/offline/services/tile_http.dart';
import '../services/sync_service.dart';
import '../l10n/l10n.dart';
import '../services/notification_service.dart';
import '../state/app_settings.dart';
import 'about_ai_screen.dart';
import 'credits_screen.dart';
import 'design_system_screen.dart';
import 'privacy_screen.dart';
import '../config/app_constants.dart';
import 'eval/eval_tools_screen.dart';
import '../config/app_theme.dart';
import 'onboarding_screen.dart';
import '../state/auth_controller.dart';

/// সেটিংস: ভাষা, নোটিফিকেশন, AI সম্পর্কে, পরিচিতি আবার দেখা।
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _versionTaps = 0;

  /// "সংস্করণ" ৭ বার চাপলে মূল্যায়নের টুল (প্রজেক্ট রিপোর্টের জন্য) খোলে।
  void _tapVersion() {
    if (appSettings.evalToolsUnlocked) return;
    _versionTaps++;
    final left = 7 - _versionTaps;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (left <= 0) {
      appSettings.unlockEvalTools();
      messenger.showSnackBar(SnackBar(content: Text(tr.evalUnlockedSnack)));
    } else if (left <= 3) {
      messenger.showSnackBar(SnackBar(
          content: Text(tr.evalTapsLeft(num0(left))),
          duration: const Duration(milliseconds: 800)));
    }
  }

  Future<bool> _permission() async {
    final granted = await NotificationService.instance.requestPermission();
    if (!granted && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.offPermission)));
    }
    return granted;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.settingsTitle),
      ),
      body: ListenableBuilder(
        listenable: appSettings,
        builder: (context, _) => ListView(
          children: [
            if (authController.isLoggedIn)
              ListTile(
                leading:
                    Icon(Icons.account_circle_outlined, color: pal.primary),
                title: Text(l.prTitle, style: _item),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => PersonalProfileScreen.open(context),
              ),
            // চেহারা (থিম) — সবার উপরে, তিনটি বিকল্প
            _header(_both('Appearance', 'চেহারা')),
            _selector<ThemeMode>(
              value: appSettings.themeMode,
              onChanged: appSettings.setThemeMode,
              options: [
                (
                  ThemeMode.system,
                  l.themeSystem,
                  Icons.brightness_auto_rounded
                ),
                (ThemeMode.light, l.themeLight, Icons.light_mode_rounded),
                (ThemeMode.dark, l.themeDark, Icons.dark_mode_rounded),
              ],
            ),
            _note(l.themeNote),
            // ভাষা — তিনটি বিকল্প, বাংলা অঙ্ক
            _header(_both('Language', 'ভাষা')),
            _selector<LanguageMode>(
              value: appSettings.language,
              onChanged: appSettings.setLanguage,
              options: [
                (LanguageMode.system, l.langSystem, Icons.phone_iphone_rounded),
                (LanguageMode.bangla, l.langBangla, Icons.translate_rounded),
                (LanguageMode.english, l.langEnglish, Icons.abc_rounded),
              ],
            ),
            SwitchListTile(
              value: appSettings.banglaDigits,
              onChanged:
                  appSettings.isBangla ? appSettings.setBanglaDigits : null,
              title: Text(l.banglaDigits, style: _item),
              subtitle: Text(l.banglaDigitsSub, style: _sub),
            ),
            _note(l.settingsLanguageNote),
            _header(l.settingsNotifications),
            SwitchListTile(
              value: appSettings.notifyMyReports,
              onChanged: (on) async {
                if (on && !await _permission()) return;
                if (mounted) appSettings.setNotifyMyReports(on);
              },
              title: Text(l.notifyMine, style: _item),
              subtitle: Text(l.notifyMineSub, style: _sub),
            ),
            SwitchListTile(
              value: appSettings.notifyNearby,
              onChanged: (on) async {
                if (on && !await _permission()) return;
                if (mounted) appSettings.setNotifyNearby(on);
              },
              title: Text(l.notifyNearby, style: _item),
              subtitle: Text(l.notifyNearbySub, style: _sub),
            ),
            _note(l.notifyNote),
            _note(l.offHint),
            ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(l.offAllow),
                onTap: _permission),
            ListTile(
                leading: const Icon(Icons.sync), title: Freshness(syncService)),
            ListTile(
                leading: const Icon(Icons.layers_clear_outlined),
                title: Text(l.offClear),
                subtitle: Text(l.offCache),
                onTap: () async {
                  var message = l.offDone;
                  try {
                    await TileHttp.shared.clear();
                  } catch (_) {
                    message = l.offError;
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(message)));
                  }
                }),
            _header(l.privacyTitle),
            ListTile(
              leading: Icon(Icons.privacy_tip_rounded, color: pal.primary),
              title: Text(l.privacyTitle, style: _item),
              subtitle: Text(l.privAiToggle, style: _sub),
              onTap: () => PrivacyScreen.open(context),
            ),
            _header(l.settingsAbout),
            ListTile(
              leading: Icon(Icons.smart_toy_outlined, color: pal.primary),
              title: Text(l.aboutAiTitle, style: _item),
              onTap: () => AboutAiScreen.open(context),
            ),
            ListTile(
              leading: Icon(Icons.info_outline_rounded, color: pal.primary),
              title: Text(l.credits, style: _item),
              onTap: () => CreditsScreen.open(context),
            ),
            if (appSettings.evalToolsUnlocked)
              ListTile(
                leading: Icon(Icons.science_rounded, color: pal.accent),
                title: Text(l.evalToolsTitle, style: _item),
                subtitle: Text(l.evalToolsSub, style: _sub),
                onTap: () => EvalToolsScreen.open(context),
              ),
            if (appSettings.evalToolsUnlocked)
              ListTile(
                leading: Icon(Icons.palette_outlined, color: pal.accent),
                title: Text(l.dsTitle, style: _item),
                onTap: () => DesignSystemScreen.open(context),
              ),
            ListTile(
              leading: Icon(Icons.menu_book_rounded, color: pal.primary),
              title: Text(l.viewInstructionsAgain, style: _item),
              // বর্তমান ভাষায়; নাগরিক বা officer অনুযায়ী
              onTap: () => OnboardingScreen.openReview(context,
                  officer: authController.currentUser?.isOfficer ?? false),
            ),
            ListTile(
              leading: Icon(Icons.tag_rounded, color: pal.textMuted),
              title: Text(l.appVersionRow, style: _item),
              subtitle: Text('1.0 · ${tr.modelLabel(kModelShortVersion)}',
                  style: _sub),
              onTap: _tapVersion,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  static TextStyle get _item => TextStyle(color: pal.text, fontSize: 16);
  static TextStyle get _sub => TextStyle(color: pal.textMuted, fontSize: 13);

  /// দুই ভাষাতেই (বর্তমানটি আগে) — ভুল ভাষায় আটকে গেলেও খুঁজে পাওয়া যায়।
  static String _both(String en, String bn) =>
      appSettings.isBangla ? '$bn / $en' : '$en / $bn';

  /// তিনটি বিকল্পের স্পষ্ট বাছাই (বড় চাপার জায়গা, লেখা বড় হলে নিচে নামে)।
  Widget _selector<T>({
    required T value,
    required ValueChanged<T> onChanged,
    required List<(T, String, IconData)> options,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: SegmentedButton<T>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            minimumSize: const Size(48, 52),
            selectedBackgroundColor: pal.primary,
            selectedForegroundColor: pal.onPrimary,
            foregroundColor: pal.text,
          ),
          segments: [
            for (final (v, label, icon) in options)
              ButtonSegment(
                  value: v,
                  icon: Icon(icon),
                  label: Text(label, textAlign: TextAlign.center)),
          ],
          selected: {value},
          onSelectionChanged: (s) => onChanged(s.first),
        ),
      );

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(text,
            style: TextStyle(
                color: pal.primary, fontSize: 14, fontWeight: FontWeight.bold)),
      );

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(text, style: TextStyle(color: pal.textMuted, fontSize: 13)),
      );
}
