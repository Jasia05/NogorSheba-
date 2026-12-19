import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../models/user_role.dart';
import '../services/address_service.dart';
import '../services/authority_locator.dart';
import '../services/location_service.dart';
import '../services/photo_hash.dart';
import '../services/photo_privacy.dart';
import '../services/photo_storage.dart';
import '../services/report_assessment.dart';
import '../services/report_integrity.dart';
import '../services/severity.dart';
import '../services/sync_service.dart';
import '../services/tflite_service.dart';
import '../state/app_navigation.dart';
import '../state/app_settings.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import '../state/submission_log.dart';
import '../widgets/detection_photo.dart';
import 'blur_editor_screen.dart';
import '../widgets/ai_info.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// নাগরিকের রিপোর্ট: AI টাইপ ও severity ঠিক করে, নাগরিক অভিযোগ লেখেন,
/// ঠিকানা ও কর্তৃপক্ষ GPS থেকে নিজে থেকে আসে।
/// ড্যাশক্যাম বা "Recent detections" থেকে খোলা হলে আগে থেকে দেওয়া ছবি ও সেই মুহূর্তের GPS।
/// বাকি সব (AI, ঠিকানা, কর্তৃপক্ষ, অভিযোগ, নিশ্চিতকরণ) সাধারণ রিপোর্টের মতোই।
class ReportPrefill {
  final String photoPath;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;
  final DateTime capturedAt;

  const ReportPrefill({
    required this.photoPath,
    required this.capturedAt,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
  });
}

class CitizenReportScreen extends StatefulWidget {
  /// Called after the citizen acknowledges a successful submission.
  /// If null, the screen pops itself with `true` (pushed-route usage).
  final VoidCallback? onSubmitted;

  /// ড্যাশক্যাম/Recent detections থেকে আগে থেকে দেওয়া ছবি ও অবস্থান।
  final ReportPrefill? prefill;

  const CitizenReportScreen({super.key, this.onSubmitted, this.prefill});

  @override
  State<CitizenReportScreen> createState() => _CitizenReportScreenState();
}

enum _AiState { none, analyzing, detected, noDetection, failed }

class _CitizenReportScreenState extends State<CitizenReportScreen> {
  // ছবি ও AI
  String? _photoPath;
  Size? _photoSize;
  _AiState _ai = _AiState.none;
  AiAssessment? _assessment;
  String _noDetectionReason = '';
  bool _manualReview = false;
  int _captureId = 0; // পুরোনো ছবির দেরিতে আসা ফলাফল উপেক্ষা করতে

  // ভুয়া রিপোর্ট ঠেকানো
  DateTime? _capturedAt; // ছবি তোলার সময় (ফোনের ঘড়ি)

  // গোপনীয়তা: মূল ছবি শুধু এই ফোনে; দেখানো ও পাঠানো হয় ঝাপসা করা কপি (_photoPath)
  String? _originalPath;
  List<BlurRegion> _blurRegions = const [];
  bool _blurring = false;
  bool? _faceCheckOk; // null = এখনও দেখা হয়নি, false = মুখ খোঁজা যায়নি
  String? _photoHash; // dHash
  HazardReport? _duplicatePhoto; // এই ছবি দিয়ে আগেই রিপোর্ট

  // অবস্থান
  double? _lat, _lng, _accuracy;
  String? _locationSource; // 'device' | 'dashcam'
  bool _locating = false;
  String? _locationError;
  StreamSubscription<Position>? _gpsSub;
  Timer? _gpsTimeout;

  // ঠিকানা ও কর্তৃপক্ষ
  ResolvedAddress? _address;
  bool _resolvingAddress = false;
  String? _addressError;
  AuthorityMatch? _authority;
  String? _authorityError;
  String? _aiError; // ছবি পড়াই যায়নি

  // ডিবাগ প্যানেল (debug/profile build)
  Stopwatch _stepClock = Stopwatch();
  final List<String> _dSteps = [];
  String _dAnalysis = '—', _dAddress = '—', _dAuthority = '—', _dSubmit = '—';

  final _complaint = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    TFLiteService().loadModel();
    _complaint.addListener(() => setState(() {}));
    final prefill = widget.prefill;
    if (prefill != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _usePrefill(prefill));
    }
  }

  /// ড্যাশক্যামের ছবি ও সেই মুহূর্তের GPS দিয়ে শুরু।
  Future<void> _usePrefill(ReportPrefill prefill) async {
    final Uint8List original;
    try {
      original = await File(prefill.photoPath).readAsBytes();
    } catch (e) {
      return _snack(tr.photoMissing('$e'));
    }
    // পুরোনো ডিটেকশন: ঘটনাস্থলে নতুন ছবি লাগবে
    final stale = photoAgeProblem(prefill.capturedAt, DateTime.now());
    if (stale != null) {
      setState(() => _aiError = stale);
      return;
    }
    final lat = prefill.latitude, lng = prefill.longitude;
    await _processPhoto(original,
        capturedAt: prefill.capturedAt,
        knownLocation: lat == null || lng == null
            ? null
            : (latitude: lat, longitude: lng, accuracy: prefill.gpsAccuracy));
  }

  @override
  void dispose() {
    _gpsSub?.cancel();
    _gpsTimeout?.cancel();
    _complaint.dispose();
    super.dispose();
  }

  // ─────────────────────────── Capture ───────────────────────────

  /// শুধু ক্যামেরা (গ্যালারি নয়) — ছবিটা এখনই, ঘটনাস্থলে তোলা।
  Future<void> _takePhoto() async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: kPhotoMaxSide.toDouble(),
          maxHeight: kPhotoMaxSide.toDouble(),
          imageQuality: kPhotoJpegQuality);
    } catch (e) {
      _snack(tr.cameraOpenFailed('$e'));
      return;
    }
    if (file == null || !mounted) return;
    final capturedAt = DateTime.now();
    await _processPhoto(await file.readAsBytes(), capturedAt: capturedAt);
  }

  /// ধাপের লগ (debugPrint + ডিবাগ প্যানেল), ছবি আসার সময় থেকে কত ms।
  void _step(String message) {
    final ms = _stepClock.elapsedMilliseconds;
    debugPrint("📋 Report +${ms}ms: $message");
    _dSteps.add("+${ms}ms $message");
    if (_dSteps.length > 14) _dSteps.removeAt(0);
  }

  /// ছবি স্বাভাবিক করা, অবস্থান (দেওয়া থাকলে সেটা, না হলে EXIF/বর্তমান) ও AI।
  /// প্রতিটি ধাপ আলাদা try/catch-এ — একটা ব্যর্থ হলেও বাকিগুলো চলে।
  Future<void> _processPhoto(
    Uint8List original, {
    required DateTime capturedAt,
    ({double latitude, double longitude, double? accuracy})? knownLocation,
  }) async {
    final id = ++_captureId;
    _gpsSub?.cancel();
    _gpsTimeout?.cancel();
    _stepClock = Stopwatch()..start();
    _dSteps.clear();
    setState(() {
      _photoPath = null;
      _photoSize = null;
      _ai = _AiState.analyzing;
      _aiError = null;
      _assessment = null;
      _manualReview = false;
      _lat = _lng = _accuracy = null;
      _locationSource = null;
      _locationError = null;
      _address = null;
      _addressError = null;
      _authority = null;
      _authorityError = null;
      _locating = false;
      _capturedAt = capturedAt;
      _photoHash = null;
      _originalPath = null;
      _blurRegions = const [];
      _blurring = false;
      _faceCheckOk = null;
      _duplicatePhoto = null;
    });
    _step(
        "photo received (${original.length ~/ 1024} KB, ${knownLocation != null ? 'dashcam' : 'camera'})");

    // EXIF ঘোরানো প্রয়োগ + ≤1280px JPEG (আলাদা isolate; top-level helper)
    final Uint8List normalized;
    try {
      normalized = await compressPhotoInBackground(original);
      final tmp = File(
          '${(await getTemporaryDirectory()).path}/report_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await tmp.writeAsBytes(normalized, flush: true);
      if (!mounted || id != _captureId) return;
      setState(() {
        _photoPath = tmp.path;
        _originalPath = tmp.path;
      });
      _step(
          "photo normalized (${normalized.length ~/ 1024} KB) → ${tmp.path.split('/').last}");
      unawaited(_checkDuplicatePhoto(id, normalized));
      unawaited(_blurFaces(id));
    } catch (e) {
      _step("photo processing FAILED: $e");
      if (!mounted || id != _captureId) return;
      setState(() {
        _ai = _AiState.none;
        _aiError = tr.cantReadPhoto('$e');
      });
      _snack(tr.cantReadPhoto('$e'));
      return;
    }

    // অবস্থান AI-এর সাথে একসাথে চলে; কোনোটা ব্যর্থ হলেও অন্যটা চলতে থাকে
    if (knownLocation != null) {
      setState(() {
        _lat = knownLocation.latitude;
        _lng = knownLocation.longitude;
        _accuracy = knownLocation.accuracy;
        _locationSource = 'dashcam';
      });
      _step(
          "location from dashcam: ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}"
          "${_accuracy == null ? '' : ' ±${_accuracy!.round()} m'}");
      unawaited(_resolvePlace(id));
    } else {
      unawaited(_startGps(id));
    }

    try {
      await _analyze(id, normalized);
    } catch (e) {
      _step("AI analysis FAILED: $e");
      if (!mounted || id != _captureId) return;
      setState(() {
        _ai = _AiState.failed;
        _noDetectionReason = tr.aiFailed('$e');
        _dAnalysis = "failed: $e";
      });
    }
  }

  /// মুখ খুঁজে ঝাপসা কপি বানানো (মূল ছবি অপরিবর্তিত, শুধু এই ফোনে থাকে)।
  Future<void> _blurFaces(int id) async {
    final original = _originalPath;
    if (original == null) return;
    setState(() => _blurring = true);
    final t = Stopwatch()..start();
    final faces = await detectFaces(original);
    if (!mounted || id != _captureId) return;
    _step(faces == null
        ? "face detection unavailable"
        : "faces: ${faces.length} in ${t.elapsedMilliseconds} ms");
    await _applyBlur(id, faces ?? const []);
    if (mounted && id == _captureId) {
      setState(() => _faceCheckOk = faces != null);
    }
  }

  Future<void> _applyBlur(int id, List<BlurRegion> regions) async {
    final original = _originalPath;
    if (original == null) return;
    setState(() => _blurring = true);
    try {
      final path = await writeRedactedTemp(original, regions);
      if (!mounted || id != _captureId) return;
      setState(() {
        _photoPath = path;
        _blurRegions = regions;
      });
    } catch (e) {
      _step("blur FAILED: $e");
    } finally {
      if (mounted && id == _captureId) setState(() => _blurring = false);
    }
  }

  /// নম্বর প্লেট ইত্যাদি হাতে ঝাপসা করা (মূল ছবির উপর, আগের জায়গাসহ)।
  Future<void> _editBlur() async {
    final original = _originalPath;
    if (original == null) return;
    final id = _captureId;
    final regions = await BlurEditorScreen.open(context,
        imagePath: original, initial: _blurRegions);
    if (regions != null && mounted && id == _captureId) {
      await _applyBlur(id, regions);
    }
  }

  /// এই ছবি (বা প্রায় একই ছবি) দিয়ে আগে রিপোর্ট হয়েছে কি না — ফোনের সব রিপোর্টে
  /// (sync হওয়া অন্যদের রিপোর্টও)। সার্ভারে যাচাই জমা দেওয়ার সময়।
  Future<void> _checkDuplicatePhoto(int id, Uint8List jpeg) async {
    try {
      final hash = await dHashInBackground(jpeg);
      if (!mounted || id != _captureId) return;
      final dup = findDuplicatePhoto(hazardStore.all, hash);
      _step(
          "photo hash $hash${dup == null ? '' : ' — DUPLICATE of ${dup.id}'}");
      setState(() {
        _photoHash = hash;
        _duplicatePhoto = dup;
      });
    } catch (e) {
      _step("photo hash FAILED: $e");
    }
  }

  Future<void> _analyze(int id, Uint8List jpeg) async {
    final tflite = TFLiteService();
    final t = Stopwatch()..start();
    await tflite.loadModel();
    if (!tflite.isModelLoaded) {
      _step("model NOT loaded: ${tflite.loadError}");
      _dAnalysis = "model not loaded";
      return _setAiFailure(id, tr.aiFailedModel('${tflite.loadError}'));
    }
    _step("model ready (${tflite.delegateName})");
    final out = await tflite.detectImageBytes(jpeg,
        threshold: kPhotoConfidenceThreshold);
    if (!mounted || id != _captureId) return;
    if (out == null) {
      _step("detector returned nothing");
      _dAnalysis = "no output";
      return _setAiFailure(id, tr.aiFailedDecode);
    }
    _step(
        "detected ${out.recognitions.length} box(es) in ${out.inferenceMs.toStringAsFixed(0)} ms "
        "(frame ${out.frameWidth}×${out.frameHeight}, total ${t.elapsedMilliseconds} ms)");
    if (out.skippedReason != null) {
      _dAnalysis = "skipped: ${out.skippedReason}";
      return _setNoDetection(id, tr.photoTooDark);
    }
    final assessment = assessPhotoDetections(out.recognitions);
    _dAnalysis = assessment == null
        ? "no hazard (${out.recognitions.length} raw) in ${t.elapsedMilliseconds} ms"
        : "${assessment.type.label} ${(assessment.confidence * 100).round()}% · "
            "sev ${assessment.severity.severity} in ${t.elapsedMilliseconds} ms";
    if (assessment == null) return _setNoDetection(id, '');
    setState(() {
      _photoSize = Size(out.frameWidth.toDouble(), out.frameHeight.toDouble());
      _assessment = assessment;
      _ai = _AiState.detected;
    });
  }

  void _setNoDetection(int id, String reason) {
    if (!mounted || id != _captureId) return;
    setState(() {
      _ai = _AiState.noDetection;
      _noDetectionReason = reason;
    });
  }

  void _setAiFailure(int id, String message) {
    if (!mounted || id != _captureId) return;
    setState(() {
      _ai = _AiState.failed;
      _noDetectionReason = message;
    });
  }

  // ─────────────────────────── Location ───────────────────────────

  /// লাইভ GPS: নির্ভুলতা দেখাতে থাকে, ≤ kReportMaxGpsAccuracyMeters হলে বা
  /// kGpsImproveTimeout পরে থামে।
  Future<void> _startGps(int id) async {
    _gpsSub?.cancel();
    _gpsTimeout?.cancel();
    setState(() {
      _locating = true;
      _locationError = null;
    });
    _step("waiting for GPS…");
    if (!await ensureLocationPermission()) {
      _step("location permission/service OFF");
      if (!mounted || id != _captureId) return;
      return setState(() {
        _locating = false;
        _locationError = tr.locationOffSettings;
      });
    }
    void finish(String why) {
      _gpsSub?.cancel();
      _gpsTimeout?.cancel();
      if (!mounted || id != _captureId) return;
      _step(
          "GPS done ($why): ${_accuracy == null ? 'no fix' : '±${_accuracy!.round()} m'}");
      setState(() {
        _locating = false;
        if (_lat == null) {
          _locationError = tr.noGpsFix;
        } else if (!_gpsUsable) {
          _locationError = tr.gpsOnly(num0(_accuracy!.round()),
              num0(kReportMaxGpsAccuracyMeters.round()));
        }
      });
      if (_lat != null) _resolvePlace(id);
    }

    _gpsTimeout = Timer(kGpsImproveTimeout, () => finish('timeout'));
    _gpsSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best, distanceFilter: 0),
    ).listen((p) {
      if (!mounted || id != _captureId) return;
      if (_accuracy == null || p.accuracy < _accuracy!) {
        final first = _lat == null;
        _applyFix(p);
        if (first) {
          _step("first GPS fix ±${p.accuracy.round()} m");
          _resolvePlace(id); // ঠিকানা/কর্তৃপক্ষ এখনই, শেষে আবার নির্ভুল ফিক্সে
        }
      }
      if (p.accuracy <= kReportMaxGpsAccuracyMeters) finish('accurate');
    }, onError: (Object e) {
      _step("GPS stream error: $e");
      if (mounted && id == _captureId) {
        setState(() => _locationError = tr.gpsError('$e'));
      }
      finish('error');
    });
  }

  void _applyFix(Position p) => setState(() {
        _lat = p.latitude;
        _lng = p.longitude;
        _accuracy = p.accuracy;
        _locationSource = 'device';
        _locationError = null;
      });

  bool get _gpsUsable => _lat != null && gpsAccuracyProblem(_accuracy) == null;

  Future<void> _waitForBetterGps() => _startGps(_captureId);

  /// কর্তৃপক্ষ (অফলাইন সীমানা) সাথে সাথে, তারপর ঠিকানা (ইন্টারনেট লাগে)।
  /// কোনোটা ব্যর্থ হলে স্পষ্ট বার্তা, বাকিটা চলতে থাকে।
  Future<void> _resolvePlace(int id) async {
    final lat = _lat, lng = _lng;
    if (lat == null || lng == null || !mounted || id != _captureId) return;
    final point = LatLng(lat, lng);
    try {
      final m = authorityLocator?.locate(point) ??
          AuthorityMatch(authorityForLocation(point), AuthorityMethod.boundary);
      setState(() {
        _authority = m;
        _authorityError =
            authorityLocator == null ? tr.boundariesNotLoaded : null;
      });
      _dAuthority = "${m.authority.shortName} (${m.method.name})";
      _step("authority: ${m.authority.shortName} via ${m.method.name}");
    } catch (e) {
      _step("authority lookup FAILED: $e");
      setState(() {
        _authority = const AuthorityMatch(
            MunicipalityAuthority.rhd, AuthorityMethod.fallback);
        _authorityError = tr.authorityFailed('$e');
      });
      _dAuthority = "failed: $e";
    }

    setState(() {
      _resolvingAddress = true;
      _addressError = null;
    });
    ResolvedAddress? address;
    try {
      address = await AddressService.instance.reverseGeocode(lat, lng);
    } catch (e) {
      _step("address lookup threw: $e");
    }
    if (!mounted || id != _captureId) return;
    _dAddress = address?.address ?? "none (offline or geocoder failed)";
    _step(address == null
        ? "address: not available"
        : "address: ${address.address}");
    setState(() {
      _address = address;
      _resolvingAddress = false;
      if (address == null) {
        _addressError = tr.addressFailed;
      }
      // সীমানার বাইরে হলে ঠিকানার শহর দিয়ে আবার চেষ্টা
      if (_authority?.method != AuthorityMethod.boundary &&
          address?.city != null &&
          authorityLocator != null) {
        _authority = authorityLocator!.locate(point, cityName: address!.city);
        _dAuthority =
            "${_authority!.authority.shortName} (${_authority!.method.name})";
      }
    });
  }

  // ─────────────────────────── Submit ───────────────────────────

  /// Submit কেন আটকে আছে (null = জমা দেওয়া যাবে)।
  String? get _blockReason {
    if (_photoPath == null) {
      return _aiError ?? tr.blockTakePhoto;
    }
    final age = photoAgeProblem(_capturedAt, DateTime.now());
    if (age != null) return age;
    if (_duplicatePhoto != null) return duplicatePhotoMessage(_duplicatePhoto!);
    if (_photoHash == null || _blurring) return tr.blockCheckingPhoto;
    if (_ai == _AiState.analyzing) {
      return tr.blockAnalysing;
    }
    if ((_ai == _AiState.noDetection || _ai == _AiState.failed) &&
        !_manualReview) {
      return tr.blockNoAiResult;
    }
    if (_ai == _AiState.none) {
      return _aiError ?? tr.blockNotAnalysed;
    }
    if (_lat == null) {
      return _locating
          ? tr.waitingForGps
          : (_locationError ?? tr.blockLocationNeeded);
    }
    if (!_gpsUsable) {
      if (_locating) {
        return tr.blockWaitingGpsNeed(num0(_accuracy?.round() ?? 0),
            num0(kReportMaxGpsAccuracyMeters.round()));
      }
      return tr.blockGpsWeak(num0(_accuracy?.round() ?? 0),
          num0(kReportMaxGpsAccuracyMeters.round()));
    }
    if (_authority == null) {
      return tr.blockAuthority;
    }
    return null;
  }

  Future<void> _onSubmitPressed() async {
    var reason = _blockReason;
    final uid = authController.currentUser?.id;
    if (reason == null && uid != null) {
      reason = await SubmissionLog.limitProblem(uid);
    }
    reason ??= await _checkDuplicateOnline();
    if (!mounted) return;
    if (reason != null) {
      _dSubmit = "blocked: $reason";
      setState(() {});
      _snack(reason);
      return;
    }
    await _confirmAndSubmit();
  }

  /// অনলাইনে থাকলে সার্ভারের সব রিপোর্টের ছবির সাথেও মেলানো। নেটওয়ার্ক না থাকলে
  /// বাধা নয় — sync-এর সময় আবার যাচাই হয় (officer-এর জন্য চিহ্ন)।
  String? _photoCheck;
  Future<String?> _checkDuplicateOnline() async {
    final sync = syncService, hash = _photoHash;
    _photoCheck = 'local';
    if (sync == null || hash == null || !sync.isOnline) return null;
    try {
      final id = await sync
          .findDuplicatePhotoOnline(hash)
          .timeout(const Duration(seconds: 6));
      _photoCheck = 'online';
      _step("online photo check: ${id ?? 'no match'}");
      if (id == null) return null;
      return tr.duplicatePhoto(id);
    } catch (e) {
      _step("online photo check skipped: $e");
      return null;
    }
  }

  Future<void> _confirmAndSubmit() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.confirmReport, style: TextStyle(color: pal.text)),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 280,
                height: 200,
                child: Center(
                  child: _photo(maxHeight: 200),
                ),
              ),
              Text(tr.privacyOnlyBlurredUploaded,
                  style: TextStyle(color: pal.textMuted, fontSize: 12)),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.pop(ctx, 'blur'),
                  icon: const Icon(Icons.blur_on_rounded),
                  label: Text(tr.blurAreasButton),
                ),
              ),
              _summaryRow(tr.sumType, _typeText()),
              _summaryRow(tr.sumSeverity, _severityText()),
              _summaryRow(tr.sumAddress, _addressText()),
              _summaryRow(tr.sumAuthority, _authority!.authority.fullName),
              _summaryRow(
                  tr.sumComplaint,
                  _complaint.text.trim().isEmpty
                      ? tr.noneDash
                      : _complaint.text.trim()),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, 'edit'),
              child: Text(tr.edit)),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'submit'),
            style: ElevatedButton.styleFrom(
                backgroundColor: pal.primary, foregroundColor: pal.onPrimary),
            child: Text(tr.submit),
          ),
        ],
      ),
    );
    if (choice == 'submit') {
      await _submit();
    } else if (choice == 'blur') {
      // ঝাপসা করার পর আবার নিশ্চিতকরণ
      await _editBlur();
      if (mounted && !_blurring) await _confirmAndSubmit();
    }
  }

  Future<void> _submit() async {
    final userId = authController.currentUser?.id;
    if (userId == null) {
      _dSubmit = "not logged in";
      _snack(tr.notLoggedIn);
      return;
    }
    setState(() => _submitting = true);
    final a = _assessment;
    final type = a?.type ?? HazardType.unknown;
    final complaint = _complaint.text.trim();
    HazardReport? saved;
    bool merged = false, persisted = false;
    try {
      final report = HazardReport(
        id: HazardReport.generateId("CITIZEN"),
        type: type,
        severity: a?.severity.severity ?? 0,
        confidence: a?.confidence ?? 0,
        latitude: _lat!,
        longitude: _lng!,
        timestamp: DateTime.now(),
        syncStatus: SyncStatus.pending,
        authority: _authority!.authority,
        reporterId: userId,
        description: complaint.isEmpty ? null : complaint,
        address: _address?.address,
        gpsAccuracy: _accuracy,
        locationSource: _locationSource,
        capturedAt: _capturedAt,
        history: [
          StatusEvent(StatusEvent.submitted, DateTime.now(), by: userId)
        ],
        photoHash: _photoHash,
        photoCheck: _photoCheck,
        aiClass: a?.main.label,
        aiConfidence: a?.confidence,
        aiSeverity: a?.severity.severity,
        allDetections: [for (final r in a?.all ?? const []) toAiDetection(r)],
        modelVersion: kModelVersion,
        facesBlurred: _blurRegions.where((r) => r.auto).length,
        areasBlurred: _blurRegions.where((r) => !r.auto).length,
        aiTrainingConsent: appSettings.aiTrainingConsent,
      );
      _step("submitting ${report.id} (${type.name}, sev ${report.severity})");

      final mergeable = type != HazardType.unknown;
      final duplicate = mergeable ? hazardStore.findDuplicateFor(report) : null;
      // একই ব্যক্তি একই হ্যাজার্ড আবার জমা দিলে confirmation বাড়ানো যাবে না
      if (duplicate != null &&
          (duplicate.reporterId == userId ||
              duplicate.confirmedBy.contains(userId))) {
        _dSubmit = "blocked: own duplicate ${duplicate.id}";
        setState(() => _submitting = false);
        _snack(tr.ownDuplicate(duplicate.id));
        return;
      }
      if (duplicate?.photoPath == null) {
        // পাঠানো হয় শুধু ঝাপসা কপি; মূলটি এই ফোনে, sync হলে মুছে যায়
        try {
          report.photoPath = await storeHazardPhotoFile(_photoPath!, report.id);
        } catch (e) {
          _step("photo store failed, keeping temp file: $e");
          report.photoPath = _photoPath;
        }
        if (_originalPath != null && _originalPath != _photoPath) {
          try {
            report.photoOriginalPath = await storeHazardPhotoFile(
                _originalPath!, '${report.id}-original');
          } catch (e) {
            _step("original store failed: $e");
          }
        }
      }
      final result = hazardStore.addOrMerge(report, allowMerge: mergeable);
      saved = result.report;
      merged = result.merged;
      persisted = await hazardStore.isPersisted(saved.id);
      await SubmissionLog.record(userId, DateTime.now());
      _step(
          "saved ${saved.id}${merged ? ' (merged)' : ''}; on disk: $persisted");
    } catch (e, st) {
      debugPrint('Submit failed: $e\n$st');
      _dSubmit = "save FAILED: $e";
      if (mounted) {
        setState(() => _submitting = false);
        await _showResult(tr.saveFailedTitle, tr.errorDetail('$e'), ok: false);
      }
      return;
    }

    // আপলোড চেষ্টা (অনলাইনে); ব্যর্থ হলেও রিপোর্ট ফোনে থাকে
    String upload;
    final sync = syncService;
    if (sync == null) {
      upload = tr.savedNoSync;
    } else if (!sync.isOnline) {
      upload = tr.savedOffline;
    } else {
      final ok = await _uploadNow(sync);
      final failed = saved.syncStatus == SyncStatus.failed || !ok;
      upload = !failed
          ? tr.uploadedTo(saved.authority.shortName)
          : tr.uploadFailed(sync.lastError ?? tr.uploadFailedUnknown);
      _step("upload: ${failed ? 'failed – ${sync.lastError}' : 'ok'}");
    }
    _dSubmit = "saved ${saved.id} · disk $persisted · $upload";
    if (!mounted) return;
    setState(() => _submitting = false);

    final body = [
      merged
          ? tr.mergedBody(saved.id, num0(saved.confirmationCount))
          : type == HazardType.unknown
              ? tr.manualSentBody(saved.authority.fullName)
              : tr.sentBody(saved.authority.fullName),
      upload,
      if (!persisted) tr.notPersisted,
    ].join("\n\n");
    await _showResult(tr.reportSubmitted, body, ok: true);
    if (!mounted) return;

    final id = saved.id;
    _reset();
    if (widget.onSubmitted != null) {
      widget.onSubmitted!();
    } else {
      Navigator.pop(context, true); // ডাকা স্ক্রিন জানে রিপোর্ট জমা হয়েছে
    }
    appNavigation.showMyReport(id); // My Reports খুলে নতুন রিপোর্টটি হাইলাইট
  }

  /// চলমান sync শেষ হওয়া পর্যন্ত অপেক্ষা করে তারপর নতুন sync (নতুন রিপোর্টসহ)।
  Future<bool> _uploadNow(SyncService sync) async {
    final deadline = DateTime.now().add(const Duration(seconds: 25));
    while (sync.isSyncing && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return sync
        .syncNow()
        .timeout(deadline.difference(DateTime.now()), onTimeout: () => false);
  }

  Future<void> _showResult(String title, String body, {required bool ok}) =>
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(children: [
            Icon(ok ? Icons.check_circle : Icons.error_outline,
                color: ok ? pal.success : pal.danger),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: TextStyle(color: pal.text))),
          ]),
          content: Text(body, style: TextStyle(color: pal.textMuted)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ok ? tr.viewInMyReports : tr.ok,
                  style: TextStyle(color: pal.primary)),
            ),
          ],
        ),
      );

  void _reset() {
    _gpsSub?.cancel();
    _gpsTimeout?.cancel();
    _captureId++;
    setState(() {
      _photoPath = null;
      _photoSize = null;
      _ai = _AiState.none;
      _aiError = null;
      _assessment = null;
      _manualReview = false;
      _lat = _lng = _accuracy = null;
      _locationSource = null;
      _capturedAt = null;
      _photoHash = null;
      _originalPath = null;
      _blurRegions = const [];
      _blurring = false;
      _faceCheckOk = null;
      _duplicatePhoto = null;
      _locationError = null;
      _locating = false;
      _address = null;
      _addressError = null;
      _authority = null;
      _authorityError = null;
      _complaint.clear();
    });
  }

  void _snack(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  // ─────────────────────────── Text helpers ───────────────────────────

  String _typeText() {
    final a = _assessment;
    if (a == null) return tr.unknownManual;
    return '${a.type.emoji} ${a.type.label} · ${num0((a.confidence * 100).round())}%';
  }

  String _severityText() {
    final a = _assessment;
    if (a == null) return tr.sevNotRated;
    return '${tr.severityOutOf(num0(a.severity.severity))} · ${severityLevelName(a.severity.severity)}';
  }

  String _addressText() {
    if (_address != null) return _address!.address;
    if (_lat == null) return "—";
    final coords = "${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}";
    return _resolvingAddress ? tr.lookingUpAddress(coords) : coords;
  }

  // ─────────────────────────── UI ───────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.reportTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _photoSection(),
            if (_photoPath == null && _aiError != null) _errorCard(_aiError!),
            if (_photoPath != null) ...[
              const SizedBox(height: 16),
              _aiSection(),
              const SizedBox(height: 16),
              _locationSection(),
              const SizedBox(height: 16),
              _authoritySection(),
              const SizedBox(height: 16),
              _complaintSection(),
              const SizedBox(height: 20),
              _submitSection(),
            ],
            if (!kReleaseMode) ...[
              const SizedBox(height: 20),
              _debugPanel(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _photo({double maxHeight = 320}) {
    final a = _assessment;
    final detections = [for (final r in a?.all ?? const []) toAiDetection(r)];
    final main = a == null ? null : toAiDetection(a.main);
    return PhotoWithDetections(
      path: _photoPath,
      imageSize: _photoSize,
      detections: detections,
      // toAiDetection নতুন অবজেক্ট বানায়, তাই একই ডিটেকশন খুঁজে নেওয়া
      highlight: main == null
          ? null
          : detections.firstWhere((d) =>
              d.label == main.label && d.score == main.score && d.x == main.x),
      maxHeight: maxHeight,
    );
  }

  Widget _photoSection() {
    if (_photoPath == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _card(),
        child: Column(children: [
          Icon(Icons.camera_alt_outlined, color: pal.primary, size: 44),
          const SizedBox(height: 8),
          Text(tr.reportIntro,
              textAlign: TextAlign.center,
              style: TextStyle(color: pal.textMuted, fontSize: 13)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _takePhoto(),
              icon: const Icon(Icons.camera_alt_rounded),
              label: Text(tr.takePhoto,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                  backgroundColor: pal.primary, foregroundColor: pal.onPrimary),
            ),
          ),
        ]),
      );
    }
    return Column(children: [
      _photo(),
      if (_duplicatePhoto != null)
        _errorCard(duplicatePhotoMessage(_duplicatePhoto!)),
      _privacyRow(),
      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        if (_capturedAt != null)
          Expanded(
            child: Text(
                tr.photoValidFor(
                    TimeOfDay.fromDateTime(_capturedAt!).format(context),
                    num0(kReportMaxPhotoAge.inMinutes)),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
        TextButton.icon(
          onPressed: () => _takePhoto(),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(tr.retake),
        ),
      ]),
    ]);
  }

  /// মুখ ঝাপসার অবস্থা ও হাতে ঝাপসা করার বোতাম।
  Widget _privacyRow() {
    final faces = _blurRegions.where((r) => r.auto).length;
    final text = _blurring || _faceCheckOk == null
        ? tr.blockCheckingPhoto
        : _faceCheckOk == false
            ? tr.faceCheckFailed
            : faces > 0
                ? tr.facesBlurredNote(num0(faces))
                : tr.noFacesFound;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(text,
              style: TextStyle(
                  color: _faceCheckOk == false ? pal.caution : pal.textMuted,
                  fontSize: 13)),
          OutlinedButton.icon(
            onPressed: _blurring || _originalPath == null ? null : _editBlur,
            icon: const Icon(Icons.blur_on_rounded, size: 18),
            label: Text(tr.blurAreasButton),
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
        ],
      ),
    );
  }

  Widget _aiSection() {
    switch (_ai) {
      case _AiState.none:
        return const SizedBox.shrink();
      case _AiState.analyzing:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _card(),
          child: Row(children: [
            const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Text(tr.analyzingPhoto, style: TextStyle(color: pal.textMuted)),
          ]),
        );
      case _AiState.detected:
        final a = _assessment!;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(tr.hazardCategoryAi),
          _readOnlyBadge(_typeText(), pal.primary),
          if (a.all.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(tr.hazardsFoundMostSevere(num0(a.all.length)),
                  style: TextStyle(color: pal.textMuted, fontSize: 12)),
            ),
          const SizedBox(height: 12),
          _label(tr.severityAi),
          _readOnlyBadge(_severityText(),
              a.severity.severity >= 4 ? pal.danger : pal.warning),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(tr.why(a.severity.explanation),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
          AiInfoLine(confidence: a.confidence, modelVersion: kModelVersion),
        ]);
      case _AiState.noDetection:
      case _AiState.failed:
        final failed = _ai == _AiState.failed;
        final color = failed ? pal.danger : pal.warning;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _card(border: color),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(failed ? Icons.error_outline : Icons.search_off_rounded,
                  color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(failed ? tr.aiFailedTitle : tr.noHazardDetected,
                    style: TextStyle(
                        color: pal.text, fontWeight: FontWeight.bold)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(
                failed
                    ? '$_noDetectionReason\n${tr.retakeOrManual}'
                    : '${_noDetectionReason.isEmpty ? '' : '$_noDetectionReason '}${tr.retakeCloser}',
                style: TextStyle(color: pal.textMuted, fontSize: 13)),
            const SizedBox(height: 10),
            Row(children: [
              ElevatedButton.icon(
                onPressed: () => _takePhoto(),
                icon: const Icon(Icons.camera_alt_rounded, size: 18),
                label: Text(tr.retake),
                style: ElevatedButton.styleFrom(
                    backgroundColor: pal.primary,
                    foregroundColor: pal.onPrimary),
              ),
            ]),
            const SizedBox(height: 4),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _manualReview,
              onChanged: (v) => setState(() => _manualReview = v ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(tr.sendManualReview,
                  style: TextStyle(color: pal.text, fontSize: 14)),
              subtitle: Text(tr.manualReviewSub,
                  style: TextStyle(color: pal.textMuted, fontSize: 12)),
            ),
            if (!failed)
              const AiInfoLine(confidence: null, modelVersion: kModelVersion),
          ]),
        );
    }
  }

  Widget _locationSection() {
    final accuracyOk = _gpsUsable;
    final color =
        _lat == null ? pal.textMuted : (accuracyOk ? pal.success : pal.warning);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.location_on, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _lat == null
                  ? (_locating ? tr.waitingForGps : tr.locationWord)
                  : _locationSource == 'dashcam'
                      ? '${tr.whereSeen}${_accuracy == null ? '' : ' · ${tr.plusMinusMeters(num0(_accuracy!.round()))}'}'
                      : _locating
                          ? tr.waitingForGpsAcc(num0(_accuracy!.round()))
                          : tr.yourLocationAcc(_accuracy == null
                              ? '?'
                              : num0(_accuracy!.round())),
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
          if (_locating)
            const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2)),
        ]),
        const SizedBox(height: 6),
        Text(_addressText(),
            style: TextStyle(color: pal.textMuted, fontSize: 13)),
        if (_addressError != null && !_resolvingAddress && _lat != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_addressError!,
                style: TextStyle(color: pal.caution, fontSize: 12)),
          ),
        if (_locationError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_locationError!,
                style: TextStyle(color: pal.warning, fontSize: 12)),
          ),
        if (_locationSource == 'dashcam' && !accuracyOk && !_locating)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _startGps(_captureId),
              icon: const Icon(Icons.my_location_rounded, size: 16),
              label: Text(tr.useCurrentLocation),
            ),
          ),
        if ((_locationSource == 'device' || _lat == null) &&
            !accuracyOk &&
            !_locating &&
            _locationSource != 'dashcam')
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _waitForBetterGps,
              icon: const Icon(Icons.gps_fixed_rounded, size: 16),
              label: Text(
                  tr.waitBetterGps(num0(kReportMaxGpsAccuracyMeters.round()))),
            ),
          ),
      ]),
    );
  }

  Widget _authoritySection() {
    final m = _authority;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label(tr.sumAuthority),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: _card(),
        child: Row(children: [
          Icon(Icons.account_balance_rounded, color: pal.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              m == null
                  ? tr.detectedFromLocation
                  : "${m.authority.fullName} · ${m.explanation}",
              style: TextStyle(color: pal.text, fontSize: 13),
            ),
          ),
          Icon(Icons.lock_outline_rounded, color: pal.outline, size: 16),
        ]),
      ),
      if (_authorityError != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_authorityError!,
              style: TextStyle(color: pal.caution, fontSize: 12)),
        ),
    ]);
  }

  Widget _complaintSection() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label(tr.complaintLabel),
      TextField(
        controller: _complaint,
        maxLines: 4,
        maxLength: kComplaintMaxLength,
        style: TextStyle(color: pal.text),
        decoration: InputDecoration(
          hintText: tr.complaintHint,
          hintStyle: TextStyle(color: pal.textMuted, fontSize: 13),
          counterStyle: TextStyle(color: pal.textMuted),
          filled: true,
          fillColor: pal.surface,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
        ),
      ),
    ]);
  }

  Widget _submitSection() {
    final hint = _blockReason ?? '';
    return Column(children: [
      if (hint.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(hint,
              textAlign: TextAlign.center,
              style: TextStyle(color: pal.caution, fontSize: 12)),
        ),
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          // সবসময় চাপা যায়; আটকে থাকলে কারণ দেখায়
          onPressed: _submitting ? null : _onSubmitPressed,
          icon: _submitting
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: pal.onPrimary))
              : const Icon(Icons.send_rounded),
          label: Text(_submitting ? tr.submitting : tr.reviewAndSubmit,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: hint.isEmpty ? pal.primary : pal.outline,
            foregroundColor: hint.isEmpty ? pal.onPrimary : pal.textMuted,
            disabledBackgroundColor: pal.outline,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    ]);
  }

  Widget _errorCard(String text) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: _card(border: pal.danger),
        child: Text(text, style: TextStyle(color: pal.text, fontSize: 13)),
      );

  /// শুধু debug/profile build-এ — release-এ kReleaseMode const হওয়ায় কোডই বাদ।
  Widget _debugPanel() {
    final tflite = TFLiteService();
    final gps = _lat == null
        ? (_locating ? "waiting…" : "no fix")
        : "${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)} "
            "±${_accuracy?.round() ?? '?'} m ($_locationSource)";
    final rows = {
      'Model': tflite.isModelLoaded
          ? "loaded (${tflite.delegateName})"
          : "NOT loaded${tflite.loadError == null ? '' : ': ${tflite.loadError}'}",
      'Analysis': _dAnalysis,
      'GPS': gps,
      'Address': _resolvingAddress ? "looking up…" : _dAddress,
      'Authority': _dAuthority,
      'Last submit': _dSubmit,
    };
    final mono =
        TextStyle(color: pal.textMuted, fontSize: 12.5, fontFamily: 'Menlo');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: _card(border: pal.accent),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text("DEBUG (not in release builds)", // debug-only
            style: TextStyle(
                color: pal.accent, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        for (final e in rows.entries)
          Text("${e.key}: ${e.value}", style: mono), // debug-only
        if (_dSteps.isNotEmpty) ...[
          const SizedBox(height: 4),
          for (final line in _dSteps) Text(line, style: mono),
        ],
      ]),
    );
  }

  // ─────────────────────────── Small widgets ───────────────────────────

  BoxDecoration _card({Color? border}) => BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(12),
        border: border == null
            ? null
            : Border.all(color: border.withValues(alpha: 0.6)),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: TextStyle(color: pal.text, fontWeight: FontWeight.bold)),
      );

  Widget _readOnlyBadge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontWeight: FontWeight.bold, fontSize: 14)),
      );

  Widget _summaryRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 80,
              child: Text(label,
                  style: TextStyle(color: pal.textMuted, fontSize: 12))),
          Expanded(
              child:
                  Text(value, style: TextStyle(color: pal.text, fontSize: 12))),
        ]),
      );
}
