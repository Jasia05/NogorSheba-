import 'package:flutter/material.dart';

import '../features/analytics/screens/analytics_screen.dart';
import '../l10n/l10n.dart';
import '../models/hazard_model.dart';
import '../services/tflite_service.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import '../state/recent_detections_store.dart';
import '../widgets/demo_data_button.dart';
import 'about_ai_screen.dart';
import 'city_scorecard_screen.dart';
import 'nearby_reports_screen.dart';
import 'recent_detections_screen.dart';
import 'ride_mode_screen.dart';
import 'settings_screen.dart';
import '../config/app_theme.dart';
import '../widgets/language_toggle.dart';
import '../config/platform_features.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback onStartDashcam;
  final VoidCallback onReportHazard;

  const HomeScreen({
    super.key,
    required this.onStartDashcam,
    required this.onReportHazard,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tflite = TFLiteService();
    final (aiStatus, aiColor) = tflite.isModelLoaded
        ? (l.homeAiReady, pal.primary)
        : tflite.loadError != null
            ? (l.homeAiFailed, pal.danger)
            : (l.homeAiLoading, pal.textMuted);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.appTitle,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          const LanguageToggle(),
          IconButton(
            tooltip: l.aboutAiTitle,
            icon: const Icon(Icons.smart_toy_outlined),
            onPressed: () => AboutAiScreen.open(context),
          ),
          IconButton(
            tooltip: l.settingsTitle,
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => SettingsScreen.open(context),
          ),
          const DemoDataButton(),
          IconButton(
            tooltip: l.logOut,
            icon: const Icon(Icons.logout_rounded),
            onPressed: authController.logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.homeGreeting(authController.currentUser?.displayName ??
                  l.defaultCitizenName),
              style: TextStyle(color: pal.textMuted, fontSize: 15),
            ),
            const SizedBox(height: 12),
            // ফোনের AI-র অবস্থা (আসল অবস্থা — লোড হয়েছে কি না)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pal.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: aiColor.withValues(alpha: 0.4)),
              ),
              child: Row(children: [
                Icon(Icons.shield_outlined, color: aiColor, size: 36),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.homeAiTitle,
                          style: TextStyle(
                              color: pal.text,
                              fontWeight: FontWeight.bold,
                              fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(aiStatus,
                          style: TextStyle(color: pal.textMuted, fontSize: 13)),
                    ],
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ড্যাশক্যাম (চালক) ও ছবি তুলে রিপোর্ট (পথচারী)
            ElevatedButton.icon(
              onPressed: onStartDashcam,
              icon: const Icon(Icons.videocam_rounded, size: 26),
              label: Text(l.homeDashcam,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                padding: const EdgeInsets.symmetric(vertical: 12),
                backgroundColor: pal.primaryStrong,
                foregroundColor: pal.onStrong,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onReportHazard,
              icon: Icon(Icons.add_a_photo_outlined, color: pal.primary),
              label: Text(l.homeReport,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: pal.primary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(
                    color: pal.primary.withValues(alpha: 0.6), width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 10),
            const _RideModeToggle(),
            const SizedBox(height: 6),

            // ড্যাশক্যামের সাম্প্রতিক ডিটেকশন (রিপোর্ট নয়)
            ListenableBuilder(
              listenable: recentDetections,
              builder: (context, _) => _link(
                  Icons.history_rounded,
                  l.homeRecent(num0(recentDetections.items.length)),
                  pal.text,
                  () => RecentDetectionsScreen.open(context)),
            ),
            _link(Icons.near_me_rounded, l.homeNearby, pal.info,
                () => NearbyReportsScreen.open(context)),
            _link(Icons.leaderboard_rounded, l.homeScorecard, pal.success,
                () => CityScorecardScreen.open(context)),
            _link(Icons.analytics_outlined, l.anTitle, pal.primary,
                () => AnalyticsScreen.open(context)),
            const SizedBox(height: 18),

            // নিজের আসল কার্যক্রম (বানানো সংখ্যা নয়)
            Text(l.homeStatsTitle,
                style: TextStyle(
                    color: pal.text,
                    fontSize: 17,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ListenableBuilder(
              listenable: hazardStore,
              builder: (context, _) {
                final mine = hazardStore
                    .forReporter(authController.currentUser?.id ?? '');
                final fixed = mine
                    .where((r) => r.status == ComplaintStatus.repaired)
                    .length;
                final avg = tflite.stats.average;
                return Wrap(spacing: 12, runSpacing: 12, children: [
                  _statCard(l.homeStatMyReports, num0(mine.length),
                      Icons.flag_rounded, pal.warning),
                  _statCard(l.homeStatFixed, num0(fixed),
                      Icons.check_circle_rounded, pal.success),
                  _statCard(
                      l.homeStatInference,
                      avg == null ? "—" : l.msValue(num0(avg.round())),
                      Icons.speed,
                      pal.accent),
                ]);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _link(IconData icon, String text, Color color, VoidCallback onTap) =>
      TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            alignment: Alignment.centerLeft),
        icon: Icon(icon, color: color),
        label: Text(text,
            style: TextStyle(
                color: color, fontSize: 15, fontWeight: FontWeight.bold)),
      );

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  color: pal.text, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(title, style: TextStyle(color: pal.textMuted, fontSize: 13)),
        ],
      ),
    );
  }
}

/// "যাত্রা মোড": চালু করলে Ride mode স্ক্রিন খোলে; সেখান থেকে বের হলে বন্ধ।
class _RideModeToggle extends StatefulWidget {
  const _RideModeToggle();

  @override
  State<_RideModeToggle> createState() => _RideModeToggleState();
}

class _RideModeToggleState extends State<_RideModeToggle> {
  bool _on = false;

  Future<void> _toggle(bool on) async {
    if (!on) return;
    setState(() => _on = true);
    try {
      await RideModeScreen.open(context);
    } catch (e) {
      // চুপচাপ ব্যর্থ নয়
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr.rideOpenFailed('$e'))));
      }
    }
    if (mounted) setState(() => _on = false);
  }

  @override
  Widget build(BuildContext context) {
    // ListTile-এর ripple দেখাতে নিজের Material (রঙিন Container-এ ঢাকা পড়ে)
    return Material(
      color: pal.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: pal.warning.withValues(alpha: 0.5)),
      ),
      child: SwitchListTile(
        value: _on,
        // ডেস্কটপে বন্ধ, কারণসহ
        onChanged: PlatformFeatures.rideMode ? _toggle : null,
        activeThumbColor: pal.warning,
        secondary:
            Icon(Icons.two_wheeler_rounded, color: pal.warning, size: 30),
        title: Text(context.l10n.rideTitle,
            style: TextStyle(
                color: pal.text, fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text(
            PlatformFeatures.rideMode
                ? context.l10n.rideToggleSub
                : context.l10n.phoneOnlyRide,
            style: TextStyle(color: pal.textMuted, fontSize: 13)),
      ),
    );
  }
}
