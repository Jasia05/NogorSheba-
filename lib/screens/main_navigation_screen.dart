import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/notification_service.dart';
import '../state/app_navigation.dart';

import 'citizen_report_screen.dart';
import 'home_screen.dart';
import 'live_dashcam_screen.dart';
import 'hazard_map_screen.dart';
import 'my_reports_screen.dart';
import 'report_details_screen.dart';
import '../widgets/sync_widgets.dart';
import '../config/app_theme.dart';
import '../config/platform_features.dart';
import '../widgets/phone_only_notice.dart';

/// Citizen / General User shell.

class MainNavigationScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const MainNavigationScreen({super.key, required this.cameras});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    appNavigation.addListener(_onNavigationRequest);
  }

  @override
  void dispose() {
    appNavigation.removeListener(_onNavigationRequest);
    super.dispose();
  }

  /// অন্য স্ক্রিন থেকে ট্যাব বদলের অনুরোধ (যেমন রিপোর্ট জমার পরে My Reports)।
  void _onNavigationRequest() {
    if (!mounted) return;
    final tab = appNavigation.takeTabRequest();
    if (tab != null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      setState(() => _currentIndex = tab);
    }
    final reportId = appNavigation.takeReportRequest();
    if (reportId != null && NotificationService.instance.canOpen(reportId)) {
      ReportDetailsScreen.open(context, reportId);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // অ্যাপ চালুর সময় নোটিফিকেশন চেপে খোলা হলে
    if (appNavigation.pendingReportId != null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _onNavigationRequest());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final screens = [
      HomeScreen(
        onStartDashcam: () => setState(() => _currentIndex = 1),
        onReportHazard: () => setState(() => _currentIndex = 3),
      ),
      // ডেস্কটপে ক্যামেরা/AI নেই: কেন, আর এখানে কী করা যায়
      if (PlatformFeatures.dashcam)
        LiveDashcamScreen(cameras: widget.cameras)
      else
        PhoneOnlyNotice(
            icon: Icons.videocam_off_rounded, message: l.phoneOnlyDashcam),
      const HazardMapScreen(),
      if (PlatformFeatures.camera)
        CitizenReportScreen(
            onSubmitted: () =>
                setState(() => _currentIndex = AppNavigation.myReportsTab))
      else
        PhoneOnlyNotice(
            icon: Icons.no_photography_rounded, message: l.phoneOnlyReport),
      const MyReportsScreen(),
    ];

    return Scaffold(
      body: Column(children: [
        Expanded(child: screens[_currentIndex]),
        const OfflineBanner(),
      ]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: pal.primary,
        unselectedItemColor: pal.textMuted,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard_rounded),
            label: l.navHome,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.camera_alt_rounded),
            label: l.navDashcam,
          ),
          BottomNavigationBarItem(
              icon: const Icon(Icons.map_rounded), label: l.navMap),
          BottomNavigationBarItem(
            icon: const Icon(Icons.add_a_photo_rounded),
            label: l.navReport,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.assignment_rounded),
            label: l.navMyReports,
          ),
        ],
      ),
    );
  }
}
