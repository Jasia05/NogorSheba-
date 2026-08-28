import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'live_dashcam_screen.dart';
import 'hazard_map_screen.dart';
import 'offline_reports_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const MainNavigationScreen({super.key, required this.cameras});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onStartDashcam: () => setState(() => _currentIndex = 1)),
      LiveDashcamScreen(cameras: widget.cameras),
      const HazardMapScreen(),
      const OfflineReportsScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF0F172A),
        selectedItemColor: Colors.cyanAccent,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: "Home",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt_rounded),
            label: "Dashcam",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.map_rounded), label: "Map"),
          BottomNavigationBarItem(
            icon: Icon(Icons.sync_problem_rounded),
            label: "Sync Queue",
          ),
        ],
      ),
    );
  }
}
