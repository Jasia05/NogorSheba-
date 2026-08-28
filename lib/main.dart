import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'screens/main_navigation_screen.dart';

List<CameraDescription> availableCamerasList = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    availableCamerasList = await availableCameras();
  } catch (e) {
    debugPrint("Camera error: $e");
  }
  runApp(const RoadHazardApp());
}

class RoadHazardApp extends StatelessWidget {
  const RoadHazardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Road Hazard Edge-AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.cyan,
        useMaterial3: true,
      ),
      home: MainNavigationScreen(cameras: availableCamerasList),
    );
  }
}
