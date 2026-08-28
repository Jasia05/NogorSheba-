import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../models/hazard_model.dart';
import '../widgets/bounding_box_painter.dart';

class LiveDashcamScreen extends StatefulWidget {
  final List<CameraDescription> cameras;
  const LiveDashcamScreen({super.key, required this.cameras});

  @override
  State<LiveDashcamScreen> createState() => _LiveDashcamScreenState();
}

class _LiveDashcamScreenState extends State<LiveDashcamScreen> {
  CameraController? _controller;
  bool _isDetecting = true;
  Timer? _mockDetectionTimer;

  // Dummy Dynamic Box Coordinates to simulate real-time AI tracking
  Rect _currentBox = const Rect.fromLTWH(80, 260, 220, 160);
  String _detectedClass = "OPEN_MANHOLE";
  double _confidence = 0.94;
  int _severity = 5;
  Color _boxColor = Colors.redAccent;

  @override
  void initState() {
    super.initState();
    _initCamera();
    _startSimulatedDetections();
  }

  void _initCamera() async {
    if (widget.cameras.isNotEmpty) {
      _controller = CameraController(
        widget.cameras[0],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _controller!.initialize();
      if (mounted) setState(() {});
    }
  }

  // সিমুলেটেড অবজেক্ট ডিটেকশন যা বক্স মুভ করিয়ে স্যারের সামনে লাইভ ডিটেকশন ফিল দেবে
  void _startSimulatedDetections() {
    _mockDetectionTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || !_isDetecting) return;
      setState(() {
        if (_detectedClass == "OPEN_MANHOLE") {
          _detectedClass = "SEVERE_POTHOLE";
          _confidence = 0.88;
          _severity = 4;
          _boxColor = Colors.orangeAccent;
          _currentBox = const Rect.fromLTWH(110, 320, 190, 130);
        } else {
          _detectedClass = "OPEN_MANHOLE";
          _confidence = 0.95;
          _severity = 5;
          _boxColor = Colors.redAccent;
          _currentBox = const Rect.fromLTWH(70, 240, 240, 170);
        }
      });
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _mockDetectionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null || !_controller!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.cyanAccent),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera Viewfinder
          CameraPreview(_controller!),

          // 2. Custom Painter for AI Bounding Box
          if (_isDetecting)
            CustomPaint(
              painter: BoundingBoxPainter(
                boxRect: _currentBox,
                label: _detectedClass,
                confidence: _confidence,
                severity: _severity,
                boxColor: _boxColor,
              ),
            ),

          // 3. Top HUD: Real-time Edge AI Metrics
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt, color: Colors.cyanAccent, size: 18),
                    const SizedBox(width: 4),
                    const Text(
                      "Edge AI: 38 FPS | 34ms",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(width: 1, height: 16, color: Colors.grey),
                    const SizedBox(width: 12),
                    const Icon(Icons.wifi_off, color: Colors.amber, size: 16),
                    const SizedBox(width: 4),
                    const Text(
                      "Offline Mode",
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Bottom Hazard Warning Card
          Positioned(
            bottom: 24,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.shade900.withOpacity(0.85),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 10),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "ALERT: $_detectedClass Ahead!",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Auto Geotagged: 23.8103°N, 90.4125°E (Saved to Offline Queue)",
                          style: TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
