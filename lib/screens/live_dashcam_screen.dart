import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../services/dashcam_recorder.dart';
import '../services/detection_display.dart';
import '../services/detection_geometry.dart';
import '../services/frame_snapshot.dart';
import '../services/hazard_alert_service.dart';
import '../services/hazard_confirmation.dart';
import '../services/location_service.dart';
import '../services/model_debug.dart';
import '../services/severity.dart';
import '../services/report_assessment.dart';
import '../services/tflite_service.dart';
import '../state/recent_detections_store.dart';
import 'citizen_report_screen.dart';
import 'recent_detections_screen.dart';
import '../l10n/l10n.dart';
import 'package:battery_plus/battery_plus.dart';
import '../services/evaluation.dart';
import '../state/eval_store.dart';
import '../config/app_theme.dart';

/// ক্যামেরা/ছবি সম্পাদনার স্ক্রিন দুই মোডেই গাঢ়।
const _dark = AppPalette.dark;

class LiveDashcamScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  /// মূল্যায়ন: এতক্ষণ ড্যাশক্যাম চালিয়ে ব্যাটারি খরচ মাপা, শেষে BenchmarkRecord ফেরত।
  final Duration? batteryTest;
  const LiveDashcamScreen({super.key, required this.cameras, this.batteryTest});

  @override
  State<LiveDashcamScreen> createState() => _LiveDashcamScreenState();
}

class _LiveDashcamScreenState extends State<LiveDashcamScreen> {
  CameraController? _controller;
  CameraDescription? _camera;
  bool _isCameraReady = false;
  final TFLiteService _tfliteService = TFLiteService();

  // বক্স ও সতর্কতা কার্ড: সবসময় শেষ ফ্রেমের ফলাফল, ১ সেকেন্ড ফলাফল না এলে মুছে যায়
  final _display = DetectionDisplay<_Detection>();

  // অন্ধকার/একরঙা ফ্রেমের কারণে inference বাদ গেলে কারণ (স্ট্যাটাস পিলে)
  String? _frameSkipReason;
  double _brightness = 0;
  double _brightnessStdDev = 0;
  final _confirmer = DetectionConfirmer();
  final _alerts = HazardAlertService();
  Size _frameSize = Size.zero; // upright ফ্রেমের মাপ
  int _frameRotation = 0;
  bool _isBusy = false; // আগের ফ্রেম শেষ না হলে নতুন ফ্রেম বাদ
  double _confidenceThreshold = kDefaultConfidenceThreshold;
  Timer? _desktopFallbackTimer;

  // সেভ: GPS stream, শেষ ফ্রেমের ছবি, cooldown, নোটিশ
  StreamSubscription<Position>? _positionSub;
  Position? _lastPosition;
  bool _locationDenied = false;
  Future<Uint8List> Function()? _snapshotOfLastFrame;
  // ড্যাশক্যাম কখনো রিপোর্ট বানায় না: confirm হওয়া হ্যাজার্ড শুধু "Recent detections"-এ
  final _recorder = DashcamRecorder(recentDetections);
  bool _openingReport = false;
  String? _saveNotice;
  bool _saveNoticeOk = true;
  Timer? _saveNoticeTimer;

  // Performance HUD
  double _fps = 0;
  double _inferenceMs = 0;
  int? _lastResultMicros;
  final _stats = _LatencyStats(kLatencyAverageWindow);
  bool _showDebug = false;

  @override
  void initState() {
    super.initState();
    // ড্যাশক্যাম চলাকালীন স্ক্রিন বন্ধ হবে না
    WakelockPlus.enable();
    _display.addListener(_onDisplayChanged);
    _alerts.init();
    _initAIAndCamera();
    if (widget.batteryTest != null) _startBatteryTest();
  }

  // ─────────────── ব্যাটারি পরীক্ষা (মূল্যায়ন) ───────────────

  static String _formatLeft(Duration d) {
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${num0(s ~/ 60)}:${num0(s % 60).padLeft(2, num0(0))}';
  }

  final _battery = Battery();
  int? _batteryStart;
  DateTime? _testStartedAt;
  Timer? _testTicker;
  final List<double> _testInferenceMs = [];
  bool _testSaved = false;

  Future<void> _startBatteryTest() async {
    try {
      _batteryStart = await _battery.batteryLevel;
    } catch (_) {}
    _testStartedAt = DateTime.now();
    _testTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final left =
          widget.batteryTest! - DateTime.now().difference(_testStartedAt!);
      if (left <= Duration.zero) {
        _finishBatteryTest(complete: true);
      } else {
        setState(() {});
      }
    });
  }

  /// সেশনের ফল সংরক্ষণ (আগে বের হলেও, অন্তত ১ মিনিট চললে)।
  Future<BenchmarkRecord?> _finishBatteryTest({required bool complete}) async {
    if (_testSaved || _testStartedAt == null) return null;
    _testTicker?.cancel();
    final minutes = DateTime.now().difference(_testStartedAt!).inSeconds / 60;
    if (minutes < 1) return null;
    _testSaved = true;
    int? end;
    try {
      end = await _battery.batteryLevel;
    } catch (_) {}
    final t = TimingSummary.of(_testInferenceMs);
    final record = BenchmarkRecord(
      at: _testStartedAt!,
      kind: 'battery',
      runs: _testInferenceMs.length,
      avgMs: t?.average ?? 0,
      minMs: t?.min ?? 0,
      maxMs: t?.max ?? 0,
      p95Ms: t?.p95 ?? 0,
      // সেশনে আসলে প্রতি সেকেন্ডে কয়টি ফ্রেম বিশ্লেষণ হয়েছে
      fps: _testInferenceMs.length / (minutes * 60),
      delegate: _tfliteService.delegateName,
      modelVersion: kModelVersion,
      device: '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
      batteryStart: _batteryStart,
      batteryEnd: end,
      minutes: minutes,
    );
    await evalStore.addBenchmark(record);
    if (complete && mounted) Navigator.of(context).pop(record);
    return record;
  }

  Future<void> _initAIAndCamera() async {
    // ১. আসল এআই মডেল লোড (worker isolate + delegate নির্বাচন)
    await _tfliteService.loadModel();
    if (!mounted) return;
    // লোড ব্যর্থ হলে পুরো error দেখাতে ডিবাগ প্যানেল খোলা
    setState(() => _showDebug = !_tfliteService.isModelLoaded || _showDebug);

    // ২. ক্যামেরা ইনিশিয়ালাইজেশন (পেছনের ক্যামেরা অগ্রাধিকার)
    if (widget.cameras.isEmpty) return;
    _camera = widget.cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => widget.cameras.first,
    );
    try {
      _controller = CameraController(
        _camera!,
        ResolutionPreset.medium,
        enableAudio: false,
        // Android CameraX শুধু YUV দেয়; iOS-এ BGRA সবচেয়ে সহজ
        imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
            ? ImageFormatGroup.yuv420
            : ImageFormatGroup.bgra8888,
      );
      await _controller!.initialize();
      if (!mounted) return;
      setState(() => _isCameraReady = true);
      // মডেল সফলভাবে লোড না হলে ফ্রেম স্ট্রিম শুরুই হবে না (Retry-তে শুরু হবে)
      if (_tfliteService.isModelLoaded) await _startLiveDetection();
      // ক্যামেরা পারমিশনের পরে লোকেশন (একসাথে দুটো ডায়ালগ এড়াতে)
      await _startLocationStream();
    } catch (e) {
      debugPrint("Camera init error: $e");
    }
  }

  Future<void> _retryModelLoad() async {
    setState(() {});
    await _tfliteService.retryLoad();
    if (!mounted) return;
    setState(() {});
    if (_tfliteService.isModelLoaded && _isCameraReady) {
      await _startLiveDetection();
    }
  }

  Future<void> _startLiveDetection() async {
    final controller = _controller;
    if (!_tfliteService.isModelLoaded ||
        controller == null ||
        !controller.value.isInitialized ||
        controller.value.isStreamingImages ||
        _desktopFallbackTimer != null) {
      return;
    }

    // First try: Real-time Camera Image Stream (Mobile: iOS / Android)
    try {
      await _controller!.startImageStream(_onCameraFrame);
      debugPrint("🚀 Live Camera Image Stream started successfully!");
    } catch (e) {
      // Fallback for macOS desktop or platforms where startImageStream is unsupported
      debugPrint(
          "startImageStream not supported ($e), activating periodic capture fallback...");
      _startPeriodicCaptureFallback();
    }
  }

  /// ড্যাশক্যাম খোলা থাকলে GPS চালু রাখা, যাতে সেভের সময় নতুন করে চাইতে না হয়।
  Future<void> _startLocationStream() async {
    if (!await ensureLocationPermission()) {
      if (mounted) setState(() => _locationDenied = true);
      return;
    }
    if (!mounted) return;
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      ),
    ).listen(
      (p) => _lastPosition = p,
      onError: (Object e) => debugPrint("GPS stream error: $e"),
    );
  }

  /// সাম্প্রতিক ও যথেষ্ট নির্ভুল GPS fix; না থাকলে null।
  Position? get _usableFix {
    final p = _lastPosition;
    if (p == null) return null;
    final age = DateTime.now().difference(p.timestamp);
    if (age > kMaxGpsFixAge || p.accuracy > kMaxGpsAccuracyMeters) return null;
    return p;
  }

  /// GPS অনুযায়ী গাড়ি চলছে কি না (> kDrivingSpeedKmh)। গতি অজানা হলে false।
  bool get _isDriving {
    final p = _lastPosition;
    if (p == null || p.speed < 0) return false;
    if (DateTime.now().difference(p.timestamp) > kMaxGpsFixAge) return false;
    return p.speed * 3.6 > kDrivingSpeedKmh;
  }

  /// Android ফ্রেম sensor orientation-এ আসে; iOS plugin আগেই upright করে দেয়।
  int _currentFrameRotation() {
    final camera = _camera;
    final controller = _controller;
    if (defaultTargetPlatform != TargetPlatform.android ||
        camera == null ||
        controller == null) {
      return 0;
    }
    return frameRotationDegrees(
      sensorOrientation: camera.sensorOrientation,
      deviceOrientation: controller.value.deviceOrientation,
      isFrontCamera: camera.lensDirection == CameraLensDirection.front,
    );
  }

  void _onDisplayChanged() {
    if (mounted) setState(() {});
  }

  /// ফলাফল ছাড়া শেষ হওয়া ফ্রেম (error/timeout/মডেল নেই): বক্স মুছে ফেলা ও
  /// confirmation-এ "কিছু দেখা যায়নি" হিসেবে গণ্য।
  void _showEmptyFrame() {
    _confirmer.addFrame(const {});
    _display.showFrame(const []);
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    // মডেল যত দ্রুত পারে তত ফ্রেম: busy থাকলে এই ফ্রেম বাদ
    if (_isBusy || !mounted || !_tfliteService.isModelLoaded) return;
    _isBusy = true;
    final pipeline = Stopwatch()..start();
    try {
      final rotation = _currentFrameRotation();
      final frame = TFLiteService.rawFrameFromCameraImage(image, rotation);
      final out = await _tfliteService.detectFrame(frame,
          threshold: _confidenceThreshold);
      if (out != null) {
        _frameRotation = rotation;
        // এই ফ্রেমের ছবি দরকার হলে পরে এনকোড (CameraImage-এর bytes Dart-এর নিজস্ব)
        _snapshotOfLastFrame = () => encodeFrameJpegInBackground(
            TFLiteService.rawFrameFromCameraImage(image, rotation));
        _onDetections(out, pipeline.elapsedMicroseconds / 1000);
      } else {
        _showEmptyFrame();
      }
    } catch (e) {
      debugPrint("Inference error: $e");
      _showEmptyFrame();
    } finally {
      _isBusy = false;
    }
  }

  void _startPeriodicCaptureFallback() {
    _desktopFallbackTimer?.cancel();
    _desktopFallbackTimer =
        Timer.periodic(const Duration(milliseconds: 500), (timer) async {
      if (!mounted ||
          _controller == null ||
          !_controller!.value.isInitialized ||
          _isBusy) {
        return;
      }

      _isBusy = true;
      try {
        final xfile = await _controller!.takePicture();
        final bytes = await xfile.readAsBytes();
        final pipeline = Stopwatch()..start();
        final out = await _tfliteService.detectImageBytes(
          bytes,
          threshold: _confidenceThreshold,
        );
        if (out != null) {
          _frameRotation = 0;
          _snapshotOfLastFrame = () async => bytes;
          _onDetections(out, pipeline.elapsedMicroseconds / 1000);
        } else {
          _showEmptyFrame();
        }
      } catch (e) {
        debugPrint("Fallback capture error: $e");
        _showEmptyFrame();
      } finally {
        _isBusy = false;
      }
    });
  }

  void _onDetections(DetectionOutput out, double pipelineMs) {
    final now = DateTime.now().microsecondsSinceEpoch;
    final last = _lastResultMicros;
    _lastResultMicros = now;
    if (last != null && now > last) {
      final instantFps = 1e6 / (now - last);
      _fps =
          _fps == 0 ? instantFps : _fps + kHudSmoothing * (instantFps - _fps);
    }
    _inferenceMs = _inferenceMs == 0
        ? out.inferenceMs
        : _inferenceMs + kHudSmoothing * (out.inferenceMs - _inferenceMs);
    _stats.add(out.inferenceMs, out.preprocessMs, pipelineMs);
    if (widget.batteryTest != null &&
        out.skippedReason == null &&
        out.inferenceMs > 0) {
      _testInferenceMs.add(out.inferenceMs);
    }

    _brightness = out.brightness;
    _brightnessStdDev = out.brightnessStdDev;
    if (out.skippedReason != null) {
      // কোনো ডিটেকশন নেই হিসেবে গণ্য: confirmation ক্ষয় হয়, বক্স মুছে যায়
      // worker (আলাদা isolate) ইংরেজি কারণ দেয়; স্ক্রিনে বর্তমান ভাষায়
      _frameSkipReason = switch (out.skippedReason) {
        null => null,
        final r when r.startsWith('Too dark') => tr.frameTooDark,
        _ => tr.frameUniform,
      };
      _frameSize = Size(out.frameWidth.toDouble(), out.frameHeight.toDouble());
      _showEmptyFrame();
      return;
    }
    _frameSkipReason = null;

    // severity + "শেষ ৬ ফ্রেমের অন্তত ৪টিতে" confirmation
    final scored = [
      for (final rec in out.recognitions)
        _Detection.from(rec, hazardTypeFromModelLabel(rec.label)),
    ];
    // বক্স স্লাইডারের threshold পর্যন্ত দেখানো হয়, কিন্তু confirm/অ্যালার্ট/সেভ
    // শুধু kAlertConfidenceThreshold-এর উপরের ও sanity filter পাস করা ডিটেকশনে
    final confirmedTypes = _confirmer.addFrame({
      for (final d in scored)
        if (d.type != null && d.eligible) d.type!,
    });
    final detections = [
      for (final d in scored)
        d.withConfirmed(d.eligible && confirmedTypes.contains(d.type)),
    ];

    // প্রতি confirmed টাইপের সবচেয়ে গুরুতর ডিটেকশনে অ্যালার্ট (cooldown সার্ভিসে)
    _Detection? cardHazard;
    for (final type in confirmedTypes) {
      final worst =
          _worstOf(detections.where((d) => d.type == type && d.confirmed));
      if (worst != null) {
        _alerts.onConfirmedHazard(type, worst.severity);
        _recordRecent(type, worst, detections);
        cardHazard = _worstOf([if (cardHazard != null) cardHazard, worst]);
      }
    }

    // বক্স = শুধু এই ফ্রেমের ডিটেকশন (খালি হলে মুছে যায়); confirmation শুধু কার্ডে
    _frameSize = Size(out.frameWidth.toDouble(), out.frameHeight.toDouble());
    _display.showFrame(detections, confirmedAlert: cardHazard);
  }

  /// Confirm হওয়া হ্যাজার্ড "Recent detections"-এ (রিপোর্ট নয়; টাইপ-প্রতি cooldown)।
  Future<void> _recordRecent(
      HazardType type, _Detection detection, List<_Detection> frame) async {
    final fix = _usableFix;
    final item = await _recorder.onConfirmed(
      type: type,
      severity: detection.severity,
      confidence: detection.rec.score,
      detections: [
        for (final d in frame)
          if (d.type != null) toAiDetection(d.rec)
      ],
      latitude: fix?.latitude,
      longitude: fix?.longitude,
      gpsAccuracy: fix?.accuracy,
      speedKmh: fix == null || fix.speed < 0 ? null : fix.speed * 3.6,
      snapshot: _snapshotOfLastFrame,
    );
    if (item != null && mounted) {
      _showSaveNotice(tr.savedToRecent(type.label), ok: true);
    }
  }

  /// এই মুহূর্তের ফ্রেম (পূর্ণ রেজোলিউশন) ও GPS দিয়ে সাধারণ রিপোর্ট স্ক্রিন খোলা।
  /// ব্যবহারকারী Submit না করলে কিছুই সেভ হয় না।
  Future<void> _reportCurrentFrame() async {
    if (_openingReport) return;
    if (_isDriving) {
      _showSaveNotice(tr.stopVehicleFirst, ok: false);
      return;
    }
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    _openingReport = true;
    final fix = _usableFix;
    final capturedAt = DateTime.now();
    try {
      String? path;
      try {
        // পূর্ণ রেজোলিউশনের ছবি
        path = (await controller.takePicture()).path;
      } catch (e) {
        // ক্যামেরা এই মুহূর্তে ছবি তুলতে না পারলে শেষ ফ্রেম
        final snapshot = _snapshotOfLastFrame;
        if (snapshot != null) {
          final f = File(
              '${(await getTemporaryDirectory()).path}/dashcam_${capturedAt.millisecondsSinceEpoch}.jpg');
          await f.writeAsBytes(await snapshot(), flush: true);
          path = f.path;
        }
      }
      if (path == null || !mounted) {
        _showSaveNotice(tr.couldntCapture, ok: false);
        return;
      }
      await _pauseDetection();
      if (!mounted) return;
      final submitted =
          await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => CitizenReportScreen(
          prefill: ReportPrefill(
            photoPath: path!,
            capturedAt: capturedAt,
            latitude: fix?.latitude,
            longitude: fix?.longitude,
            gpsAccuracy: fix?.accuracy,
          ),
        ),
      ));
      if (submitted == true) _showSaveNotice(tr.reportSubmittedTick, ok: true);
    } finally {
      _openingReport = false;
      await _resumeDetection();
    }
  }

  Future<void> _openRecent() async {
    await _pauseDetection();
    if (mounted) await RecentDetectionsScreen.open(context);
    await _resumeDetection();
  }

  /// অন্য স্ক্রিন খোলা থাকলে ক্যামেরা স্ট্রিম ও অ্যালার্ট বন্ধ।
  Future<void> _pauseDetection() async {
    final c = _controller;
    try {
      if (c != null && c.value.isStreamingImages) await c.stopImageStream();
    } catch (e) {
      debugPrint("stopImageStream error: $e");
    }
    _confirmer.reset();
    _display.clear();
  }

  Future<void> _resumeDetection() async {
    if (mounted) await _startLiveDetection();
  }

  void _showSaveNotice(String text, {required bool ok}) {
    if (!mounted) return;
    _saveNoticeTimer?.cancel();
    setState(() {
      _saveNotice = text;
      _saveNoticeOk = ok;
    });
    _saveNoticeTimer = Timer(kSaveNoticeDuration, () {
      if (mounted) setState(() => _saveNotice = null);
    });
  }

  Future<void> _toggleVoiceLanguage() async {
    final next = _alerts.preferredLanguage == VoiceLanguage.bangla
        ? VoiceLanguage.english
        : VoiceLanguage.bangla;
    final active = await _alerts.setPreferredLanguage(next);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(active == next
          ? tr.voiceAlertsLang(
              next == VoiceLanguage.bangla ? 'বাংলা' : 'English')
          : tr.banglaVoiceMissing),
    ));
  }

  /// সর্বোচ্চ severity (সমান হলে বেশি confidence)।
  static _Detection? _worstOf(Iterable<_Detection> detections) {
    _Detection? worst;
    for (final d in detections) {
      if (worst == null ||
          d.severity > worst.severity ||
          (d.severity == worst.severity && d.rec.score > worst.rec.score)) {
        worst = d;
      }
    }
    return worst;
  }

  Color _getColorForLabel(String label) {
    switch (hazardTypeFromModelLabel(label)) {
      case HazardType.severePothole:
        return _dark.danger;
      case HazardType.openManhole:
        return _dark.warning;
      case HazardType.waterloggedRoad:
        return _dark.info;
      case HazardType.roadCrack:
        return _dark.caution;
      case HazardType.unknown:
      case null:
        return _dark.textMuted;
    }
  }

  @override
  void dispose() {
    if (widget.batteryTest != null && !_testSaved) {
      // আগে বের হলে যতটুকু চলেছে ততটুকুর ফল
      _finishBatteryTest(complete: false);
    }
    _testTicker?.cancel();
    _desktopFallbackTimer?.cancel();
    WakelockPlus.disable();
    _display
      ..removeListener(_onDisplayChanged)
      ..dispose();
    _alerts.dispose();
    _positionSub?.cancel();
    _saveNoticeTimer?.cancel();
    // স্ট্রিম চলা অবস্থায় dispose করলে iOS-এ ক্র্যাশ হতে পারে: আগে স্ট্রিম বন্ধ
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      () async {
        try {
          if (controller.value.isStreamingImages) {
            await controller.stopImageStream();
          }
        } catch (e) {
          debugPrint("stopImageStream error: $e");
        }
        await controller.dispose();
      }();
    }
    super.dispose();
  }

  /// বক্সগুলো CameraPreview-এর ভেতরে, ঠিক রেন্ডার করা প্রিভিউ এলাকার উপর।
  Widget _buildDetectionOverlay() {
    return LayoutBuilder(builder: (context, constraints) {
      if (_frameSize.isEmpty) return const SizedBox.shrink();
      final previewSize = constraints.biggest;
      return ClipRect(
        child: Stack(
          children: _display.boxes.map((d) {
            final rec = d.rec;
            // Confirmed: মোটা পূর্ণ; যোগ্য কিন্তু এখনও unconfirmed: পাতলা;
            // অ্যালার্টের অযোগ্য (কম confidence/sanity filter): খুব হালকা
            final boxColor = _getColorForLabel(rec.label).withValues(
                alpha: d.confirmed ? 1.0 : (d.eligible ? 0.6 : 0.35));
            return Positioned.fromRect(
              rect: frameToPreview(rec.rect, _frameSize, previewSize),
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                      color: boxColor,
                      width: d.confirmed ? 3 : (d.eligible ? 1.5 : 1)),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Container(
                    color: boxColor,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text(
                      "${hazardTypeFromModelLabel(rec.label)?.label ?? rec.label} ${num0((rec.score * 100).toInt())}%"
                      "${d.type != null ? ' · S${d.severity}' : ''}",
                      overflow: TextOverflow.clip,
                      maxLines: 1,
                      style: TextStyle(
                        color: _dark.text,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  String _gpsStatusText() {
    if (_locationDenied) return "permission off";
    final p = _lastPosition;
    if (p == null) return "no fix";
    final age = DateTime.now().difference(p.timestamp).inSeconds;
    return "±${p.accuracy.round()} m, ${age}s old${_usableFix == null ? ' (unusable)' : ''}";
  }

  Widget _buildDebugPanel() {
    final loadError = _tfliteService.loadError;
    if (!_tfliteService.isModelLoaded && loadError != null) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppPalette.strongDanger.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _dark.danger),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr.modelFailedDetectionOff,
                style:
                    TextStyle(color: _dark.text, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            SelectableText(loadError,
                style: TextStyle(
                    color: _dark.textMuted,
                    fontSize: 12,
                    fontFamily: 'monospace')),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: _retryModelLoad,
              icon: const Icon(Icons.refresh, size: 16),
              label: Text(tr.retry),
              style: OutlinedButton.styleFrom(foregroundColor: _dark.text),
            ),
          ],
        ),
      );
    }
    final avgInference = _stats.avgInference;
    final onTarget = avgInference > 0 && avgInference < kTargetInferenceMs;
    TextSpan line(String k, String v, {Color? color}) => TextSpan(children: [
          TextSpan(text: "$k: ", style: TextStyle(color: _dark.textMuted)),
          TextSpan(text: "$v\n", style: TextStyle(color: color ?? _dark.text)),
        ]);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _dark.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              children: [
                line("Delegate", _tfliteService.delegateName),
                line(
                  "Inference avg ($kLatencyAverageWindow)",
                  "${avgInference.toStringAsFixed(1)} ms "
                      "${onTarget ? '✓' : '✗'} <$kTargetInferenceMs ms",
                  color: onTarget ? _dark.success : _dark.danger,
                ),
                line("Preprocess avg",
                    "${_stats.avgPreprocess.toStringAsFixed(1)} ms"),
                line("Pipeline avg",
                    "${_stats.avgPipeline.toStringAsFixed(1)} ms"),
                line("AI FPS", _fps.toStringAsFixed(1)),
                line("Frame",
                    "${_frameSize.width.toInt()}×${_frameSize.height.toInt()} · rot $_frameRotation°"),
                line(
                    "Last result",
                    _display.lastFrameAt == null
                        ? "none yet"
                        : "${DateTime.now().difference(_display.lastFrameAt!).inMilliseconds} ms ago · "
                            "#${_display.frameCount} · ${_display.boxes.length} box(es)"),
                line("Threshold", "${(_confidenceThreshold * 100).toInt()}%"),
                line(
                    "Frame light",
                    "mean ${_brightness.toStringAsFixed(2)} · sd "
                        "${_brightnessStdDev.toStringAsFixed(2)}"
                        "${_frameSkipReason != null ? ' (skipped)' : ''}",
                    color: _frameSkipReason != null ? _dark.caution : null),
                line("Alert/save",
                    "≥${(kAlertConfidenceThreshold * 100).toInt()}% · $kConfirmMinHits of $kConfirmWindowFrames frames"),
                line("GPS", _gpsStatusText(),
                    color: _usableFix != null ? _dark.success : _dark.warning),
                line(
                    "Voice",
                    _alerts.activeLanguage.locale +
                        (_alerts.isUsingFallbackVoice
                            ? " (Bangla not installed)"
                            : "")),
              ],
            ),
          ),
          Wrap(
            spacing: 6,
            children: [
              _debugButton(
                  Icons.image_outlined, "Save model input", _saveModelInput),
              _debugButton(Icons.science_outlined, "Self-test", _runSelfTest),
            ],
          ),
        ],
      ),
    );
  }

  Widget _debugButton(IconData icon, String label, VoidCallback onPressed) =>
      TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 14),
        label: Text(label, style: const TextStyle(fontSize: 12)),
        style: TextButton.styleFrom(
          foregroundColor: _dark.primary,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          minimumSize: const Size(0, 30),
        ),
      );

  /// মডেল যে 416×416 ইনপুট পেয়েছে তা PNG হিসেবে সেভ ও শেয়ার।
  Future<void> _saveModelInput() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final input = await _tfliteService.lastModelInput();
      if (input == null) {
        messenger.showSnackBar(SnackBar(content: Text(tr.stNoFrame)));
        return;
      }
      final path = await saveModelInputPng(input, _tfliteService.inputSize!,
          channelsFirst: _tfliteService.inputChannelsFirst);
      debugPrint("🖼 Model input saved: $path");
      await SharePlus.instance.share(ShareParams(
          files: [XFile(path)], text: "NogorSheba model input (416×416)"));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(tr.stSaveFailed('$e'))));
    }
  }

  Future<void> _runSelfTest() async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(tr.stRunning)));
    try {
      final report = await runModelSelfTest();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _dark.surface,
          title: Text(tr.stTitle, style: TextStyle(color: _dark.text)),
          content: SingleChildScrollView(
            child: SelectableText(report.summary,
                style: TextStyle(
                    color: _dark.textMuted,
                    fontSize: 12,
                    fontFamily: 'monospace')),
          ),
          actions: [
            if (report.inputPngPath != null)
              TextButton(
                onPressed: () => SharePlus.instance.share(ShareParams(
                    files: [XFile(report.inputPngPath!)],
                    text: report.summary)),
                child: Text(tr.stShareInput),
              ),
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text(tr.close)),
          ],
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(tr.stFailed('$e'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    // সতর্কতা কার্ড শুধু confirmed হ্যাজার্ডে (সবচেয়ে গুরুতরটি)
    // কার্ড: শেষ confirmed হ্যাজার্ড, আর দেখা না গেলে kAlertCardHold পরে লুকায়
    final topHazard = _display.alert;
    final modelStatus = _tfliteService.isModelLoaded
        ? (_frameSkipReason ?? "YOLOv8 · ${_tfliteService.delegateName}")
        : _tfliteService.loadError != null
            ? tr.modelFailedShort(_tfliteService.loadError!.split('\n').last)
            : tr.loadingModel;

    // ক্যামেরা/ছবির স্ক্রিন: দুই মোডেই গাঢ়, বোতাম/লেখা গাঢ় থিমের স্টাইলে
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBarsFor(Brightness.dark),
      child: Theme(
        data: darkTheme,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.batteryTest != null && _testStartedAt != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    child: Container(
                      color: _dark.accent.withValues(alpha: 0.85),
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        tr.benchSessionBanner(_formatLeft(widget.batteryTest! -
                            DateTime.now().difference(_testStartedAt!))),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: _dark.text,
                            fontSize: 15,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              // 📹 ১. লাইভ ক্যামেরা প্রিভিউ + বক্স ওভারলে (একই এলাকায়)
              if (_isCameraReady && _controller != null)
                Center(
                  child: CameraPreview(
                    _controller!,
                    child: _buildDetectionOverlay(),
                  ),
                )
              else
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: _dark.primary),
                      const SizedBox(height: 16),
                      Text(
                        tr.startingDashcam,
                        style: TextStyle(color: _dark.textMuted),
                      ),
                    ],
                  ),
                ),

              // ⚡ ২. টপ HUD মেট্রিক্স (Edge AI Telemetry)
              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Status Badge — tap করলে ডিবাগ/এরর প্যানেল
                            Flexible(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _showDebug = !_showDebug),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color: _dark.primary
                                            .withValues(alpha: 0.5)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: !_tfliteService.isModelLoaded
                                              ? _dark.warning
                                              : _frameSkipReason != null
                                                  ? _dark.caution
                                                  : _dark.success,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          modelStatus,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _dark.text,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            // Sensitivity, FPS/latency, debug toggle
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Sensitivity Toggle Button (kSensitivityLevels)
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      final i = kSensitivityLevels
                                          .indexOf(_confidenceThreshold);
                                      _confidenceThreshold = kSensitivityLevels[
                                          (i + 1) % kSensitivityLevels.length];
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.75),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: _dark.outline),
                                    ),
                                    child: Text(
                                      tr.sensitivity(num0(
                                          (_confidenceThreshold * 100)
                                              .toInt())),
                                      style: TextStyle(
                                        color: _dark.caution,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),

                                // ভয়েস ভাষা: বাংলা ⇄ English (বাংলা ভয়েস না থাকলে EN!)
                                GestureDetector(
                                  onTap: _toggleVoiceLanguage,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.75),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: _alerts.isUsingFallbackVoice
                                              ? _dark.caution
                                              : _dark.outline),
                                    ),
                                    child: Text(
                                      "🗣 ${_alerts.activeLanguage.shortLabel}"
                                      "${_alerts.isUsingFallbackVoice ? '!' : ''}",
                                      style: TextStyle(
                                        color: _alerts.isUsingFallbackVoice
                                            ? _dark.caution
                                            : _dark.text,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),

                                // Recent detections (রিপোর্ট নয়, শুধু মনে করিয়ে দেওয়া)
                                GestureDetector(
                                  onTap: _openRecent,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.75),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: _dark.outline),
                                    ),
                                    child: Badge(
                                      isLabelVisible:
                                          recentDetections.items.isNotEmpty,
                                      label: Text(
                                          "${recentDetections.items.length}"),
                                      child: Icon(Icons.history_rounded,
                                          color: _dark.text, size: 16),
                                    ),
                                  ),
                                ),

                                // Mute toggle (শব্দ ও ভয়েস; কম্পন চালু থাকে)
                                GestureDetector(
                                  onTap: () => setState(
                                      () => _alerts.muted = !_alerts.muted),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    margin: const EdgeInsets.only(right: 8),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.75),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: _alerts.muted
                                              ? _dark.danger
                                              : _dark.outline),
                                    ),
                                    child: Icon(
                                      _alerts.muted
                                          ? Icons.volume_off_rounded
                                          : Icons.volume_up_rounded,
                                      color: _alerts.muted
                                          ? _dark.danger
                                          : _dark.text,
                                      size: 16,
                                    ),
                                  ),
                                ),

                                // FPS / Latency Badge — tap করলে ডিবাগ ওভারলে
                                GestureDetector(
                                  onTap: () =>
                                      setState(() => _showDebug = !_showDebug),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.75),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: _showDebug
                                              ? _dark.primary
                                              : _dark.primary
                                                  .withValues(alpha: 0.4)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "⚡ ${_fps.toStringAsFixed(0)} FPS · ${_inferenceMs.round()} ms",
                                          style: TextStyle(
                                            color: _dark.primary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          _showDebug
                                              ? Icons.expand_less
                                              : Icons.expand_more,
                                          color: _dark.primary,
                                          size: 16,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (_showDebug) ...[
                          const SizedBox(height: 8),
                          _buildDebugPanel(),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              // 🚨 ৩. আসল হ্যাজার্ড অ্যালার্ট কার্ড (শুধুমাত্র গর্ত বা হ্যাজার্ড ডিটেক্ট হলেই ভেসে উঠবে)
              // ✓ শুধু আসলেই সেভ/merge হলে (বা কেন হয়নি) নোটিশ
              if (_saveNotice != null)
                Positioned(
                  bottom: topHazard != null ? 112 : 24,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: (_saveNoticeOk
                                ? AppPalette.strongSuccess
                                : _dark.surfaceAlt)
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _saveNotice!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: _dark.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),

              // ম্যানুয়াল "📸 Report" — এই মুহূর্তের ফ্রেম দিয়ে (চলন্ত অবস্থায় নিষ্ক্রিয়)
              if (_isCameraReady)
                Positioned(
                  right: 16,
                  bottom: topHazard != null ? 150 : 24,
                  child: FloatingActionButton.extended(
                    heroTag: 'dashcam-report',
                    onPressed: _isDriving ? null : _reportCurrentFrame,
                    backgroundColor:
                        _isDriving ? _dark.surfaceAlt : _dark.primary,
                    foregroundColor:
                        _isDriving ? _dark.textMuted : _dark.onPrimary,
                    icon: const Text("📸", style: TextStyle(fontSize: 16)),
                    label: Text(_isDriving ? tr.stopToReport : tr.navReport),
                  ),
                ),

              if (topHazard != null)
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _getColorForLabel(topHazard.rec.label)
                          .withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(color: Colors.black54, blurRadius: 10),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: _dark.text,
                          size: 36,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tr.warningAhead(topHazard.type!.label),
                                style: TextStyle(
                                  color: _dark.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tr.dashcamCardDetail(
                                    num0(topHazard.severity),
                                    num0((topHazard.rec.score * 100).toInt()),
                                    kModelShortVersion),
                                style: TextStyle(
                                    color: _dark.textMuted, fontSize: 12),
                              ),
                              const SizedBox(height: 6),
                              // চলন্ত অবস্থায় বাটন লুকানো — চালক যেন স্ক্রিন না ছোঁন
                              if (_isDriving)
                                Text(
                                  tr.savedReportWhenStop,
                                  style: TextStyle(
                                      color: _dark.text,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic),
                                )
                              else
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: OutlinedButton.icon(
                                    onPressed: _reportCurrentFrame,
                                    icon: const Icon(Icons.flag_rounded,
                                        size: 16),
                                    label: Text(tr.reportThis),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _dark.text,
                                      side: BorderSide(color: _dark.textMuted),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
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
        ),
      ),
    );
  }
}

/// শেষ N ফ্রেমের গড় latency (ডিবাগ ওভারলের জন্য)।
class _LatencyStats {
  final int window;
  final _inference = ListQueue<double>();
  final _preprocess = ListQueue<double>();
  final _pipeline = ListQueue<double>();

  _LatencyStats(this.window);

  void add(double inference, double preprocess, double pipeline) {
    for (final (q, v) in [
      (_inference, inference),
      (_preprocess, preprocess),
      (_pipeline, pipeline),
    ]) {
      q.addLast(v);
      if (q.length > window) q.removeFirst();
    }
  }

  static double _avg(ListQueue<double> q) =>
      q.isEmpty ? 0 : q.reduce((a, b) => a + b) / q.length;

  double get avgInference => _avg(_inference);
  double get avgPreprocess => _avg(_preprocess);
  double get avgPipeline => _avg(_pipeline);
}

/// একটি ডিটেকশন + তার severity ও confirmation অবস্থা।
class _Detection {
  final Recognition rec;
  final HazardType? type; // অজানা লেবেলে null
  final int severity;

  /// অ্যালার্ট/সেভের যোগ্য (confidence ≥ kAlertConfidenceThreshold ও sanity filter)।
  final bool eligible;
  final bool confirmed;

  const _Detection(
      this.rec, this.type, this.severity, this.eligible, this.confirmed);

  factory _Detection.from(Recognition rec, HazardType? type) => _Detection(
        rec,
        type,
        type == null ? 0 : computeSeverity(type, box: rec.rect),
        type != null && isAlertEligible(rec.score, rec.rect),
        false,
      );

  _Detection withConfirmed(bool value) =>
      _Detection(rec, type, severity, eligible, value);
}
