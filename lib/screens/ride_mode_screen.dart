import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../services/hazard_alert_service.dart';
import '../services/notification_service.dart';
import '../services/ride_alerts.dart';
import '../state/app_settings.dart';
import '../state/hazard_store.dart';
import '../state/demo_data.dart';
import '../services/report_integrity.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// "যাত্রা মোড / Ride mode": ক্যামেরা ছাড়া, শুধু GPS দিয়ে সামনের গৃহীত হ্যাজার্ডে সতর্কতা।
/// শুধু foreground-এ (স্ক্রিন চালু রাখা হয়), ফোনে রাখা হ্যাজার্ড থেকে — অফলাইনেও চলে।
class RideModeScreen extends StatefulWidget {
  const RideModeScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const RideModeScreen()));

  @override
  State<RideModeScreen> createState() => _RideModeScreenState();
}

enum _GpsMode { moving, stationary }

/// লোকেশনের অবস্থা — প্রতিটি সমস্যার স্পষ্ট বার্তা (চুপচাপ ব্যর্থ নয়)।
enum _Loc { checking, serviceOff, denied, deniedForever, waitingFix, ok }

class _RideModeScreenState extends State<RideModeScreen>
    with WidgetsBindingObserver {
  final _engine = RideAlertEngine();
  final _heading = HeadingTracker();
  final _alerts = HazardAlertService();
  final _battery = Battery();

  StreamSubscription<Position>? _gpsSub;
  _Loc _loc = _Loc.checking;
  LocationPermission? _permission;
  bool? _serviceOn;
  Timer? _noFixTimer;
  bool _noFixLong = false; // ২০ সেকেন্ডেও প্রথম GPS আসেনি
  double? _headingNow;
  _GpsMode _mode = _GpsMode.moving;
  DateTime? _slowSince;
  Position? _position;
  String? _gpsError;

  RideHazard? _alert; // স্ক্রিনে দেখানো শেষ সতর্কতা
  Timer? _alertHide;
  List<RideHazard> _upcoming = const [];

  final DateTime _startedAt = DateTime.now();
  int _batteryStart = -1, _batteryNow = -1;
  Timer? _batteryTimer;
  int _modeSwitches = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.riding = true;
    hazardStore.addListener(_onHazardsChanged);
    _enableWakelock();
    _alerts.init();
    _readBattery(start: true);
    _batteryTimer =
        Timer.periodic(const Duration(minutes: 1), (_) => _readBattery());
    _start();
  }

  /// সেটিংস থেকে ফিরলে আবার দেখা (অনুমতি/লোকেশন সার্ভিস চালু করে থাকতে পারেন)।
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _loc != _Loc.ok) _start();
  }

  Future<void> _enableWakelock() async {
    try {
      await WakelockPlus.enable();
    } catch (e) {
      _lastError = 'Wakelock: $e';
    }
  }

  /// নতুন হ্যাজার্ড sync হলে শেষ অবস্থান দিয়ে আবার হিসাব।
  void _onHazardsChanged() {
    final p = _position;
    if (p == null || !mounted) {
      if (mounted) setState(() {});
      return;
    }
    final r = _engine.update(
        lat: p.latitude,
        lng: p.longitude,
        heading: _headingNow,
        speedMps: p.speed < 0 ? 0 : p.speed,
        hazards: hazardStore.activeHazards);
    setState(() => _upcoming = r.upcoming);
    if (r.alerts.isNotEmpty) _warn(r.alerts.first);
  }

  String? _lastError;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationService.instance.riding = false;
    hazardStore.removeListener(_onHazardsChanged);
    _noFixTimer?.cancel();
    WakelockPlus.disable();
    _gpsSub?.cancel();
    _alertHide?.cancel();
    _batteryTimer?.cancel();
    _alerts.dispose();
    super.dispose();
  }

  Future<void> _readBattery({bool start = false}) async {
    try {
      final level = await _battery.batteryLevel;
      if (!mounted) return;
      setState(() {
        if (start) _batteryStart = level;
        _batteryNow = level;
      });
    } catch (e) {
      debugPrint("Battery read failed: $e");
    }
  }

  /// লোকেশন সার্ভিস ও অনুমতি দেখে GPS শুরু; প্রতিটি বাধার স্পষ্ট বার্তা।
  Future<void> _start({bool request = true}) async {
    setState(() => _loc = _Loc.checking);
    try {
      _serviceOn = await Geolocator.isLocationServiceEnabled();
      if (_serviceOn != true) return _setLoc(_Loc.serviceOff);
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && request) {
        perm = await Geolocator.requestPermission();
      }
      _permission = perm;
      if (perm == LocationPermission.deniedForever) {
        return _setLoc(_Loc.deniedForever);
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.unableToDetermine) {
        return _setLoc(_Loc.denied);
      }
    } catch (e) {
      _lastError = '$e';
      return _setLoc(_Loc.denied);
    }
    _setLoc(_position == null ? _Loc.waitingFix : _Loc.ok);
    _noFixTimer?.cancel();
    _noFixTimer = Timer(const Duration(seconds: 20), () {
      if (mounted && _position == null) setState(() => _noFixLong = true);
    });
    _listen(_GpsMode.moving);
  }

  void _setLoc(_Loc l) {
    if (mounted) setState(() => _loc = l);
  }

  /// চলার সময় ঘন ঘন ও নির্ভুল; থামা অবস্থায় কম নির্ভুল ও কম ঘন ঘন (ব্যাটারি বাঁচাতে)।
  void _listen(_GpsMode mode) {
    _gpsSub?.cancel();
    _mode = mode;
    final moving = mode == _GpsMode.moving;
    final distance =
        moving ? kRideMovingDistanceFilter : kRideStationaryDistanceFilter;
    final LocationSettings settings = switch (defaultTargetPlatform) {
      // শুধু অ্যাপ খোলা থাকলে (foreground); স্ক্রিন জাগিয়ে রাখা হয় — ব্যাকগ্রাউন্ড লোকেশন নয়
      TargetPlatform.iOS => AppleSettings(
          accuracy: moving
              ? LocationAccuracy.bestForNavigation
              : LocationAccuracy.high,
          distanceFilter: distance,
          activityType: ActivityType.automotiveNavigation,
          pauseLocationUpdatesAutomatically: false,
          allowBackgroundLocationUpdates: false,
          showBackgroundLocationIndicator: false,
        ),
      TargetPlatform.android => AndroidSettings(
          accuracy: moving ? LocationAccuracy.best : LocationAccuracy.medium,
          distanceFilter: distance,
          intervalDuration: Duration(seconds: moving ? 1 : 10),
        ),
      _ => LocationSettings(
          accuracy: moving ? LocationAccuracy.best : LocationAccuracy.medium,
          distanceFilter: distance),
    };
    _gpsSub = Geolocator.getPositionStream(locationSettings: settings).listen(
      _onPosition,
      onError: (Object e) {
        _lastError = '$e';
        if (mounted) setState(() => _gpsError = tr.gpsError('$e'));
        // অনুমতি তুলে নেওয়া হলে স্পষ্ট বার্তা
        _start(request: false);
      },
    );
  }

  void _onPosition(Position p) {
    final speed = p.speed < 0 ? 0.0 : p.speed;
    // থামা/চলা অনুযায়ী GPS-এর গতি বদল
    final now = DateTime.now();
    if (speed < kRideStationarySpeed) {
      _slowSince ??= now;
      if (_mode == _GpsMode.moving &&
          now.difference(_slowSince!) >= kRideStationaryAfter) {
        _modeSwitches++;
        _listen(_GpsMode.stationary);
      }
    } else {
      _slowSince = null;
      if (_mode == _GpsMode.stationary) {
        _modeSwitches++;
        _listen(_GpsMode.moving);
      }
    }

    final heading = _headingNow = _heading.update(
        lat: p.latitude,
        lng: p.longitude,
        gpsCourse: p.heading,
        speedMps: speed);
    final result = _engine.update(
      lat: p.latitude,
      lng: p.longitude,
      heading: heading,
      speedMps: speed,
      hazards: hazardStore.activeHazards,
    );
    if (!mounted) return;
    setState(() {
      _position = p;
      _gpsError = null;
      _loc = _Loc.ok;
      _noFixLong = false;
      _upcoming = result.upcoming;
    });
    if (result.alerts.isNotEmpty) _warn(result.alerts.first);
  }

  void _warn(RideHazard h) {
    NotificationService.instance.rideWarning(h.report.id);
    final type = h.report.type;
    _alerts.announce((lang) => lang == VoiceLanguage.bangla
        ? rideWarningBangla(type, h.meters)
        : rideWarningEnglish(type, h.meters));
    _alertHide?.cancel();
    setState(() => _alert = h);
    _alertHide = Timer(const Duration(seconds: 10), () {
      if (mounted) setState(() => _alert = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _position;
    final speedKmh = p == null || p.speed < 0 ? 0.0 : p.speed * 3.6;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.rideTitle),
        actions: [
          IconButton(
            tooltip: _alerts.muted ? tr.unmute : tr.muteVoice,
            icon: Icon(_alerts.muted
                ? Icons.volume_off_rounded
                : Icons.volume_up_rounded),
            onPressed: () => setState(() => _alerts.muted = !_alerts.muted),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _locationBanner(),
          _statusCard(speedKmh),
          const SizedBox(height: 12),
          if (_alert != null) _alertCard(_alert!),
          if (_alert != null) const SizedBox(height: 12),
          _upcomingCard(),
          const SizedBox(height: 12),
          _batteryCard(),
          if (!kReleaseMode) ...[
            const SizedBox(height: 12),
            _debugPanel(),
          ],
          const SizedBox(height: 16),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.stop_circle_rounded),
              label: Text(tr.endRide),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppPalette.strongDanger,
                  foregroundColor: pal.onStrong),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusCard(double speedKmh) {
    final p = _position;
    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(num0(speedKmh.round()),
              style: TextStyle(
                  color: pal.text, fontSize: 44, fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Text(tr.kmh, style: TextStyle(color: pal.textMuted, fontSize: 16)),
          const Spacer(),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_mode == _GpsMode.moving ? tr.gpsMoving : tr.gpsStopped,
                style: TextStyle(
                    color: _mode == _GpsMode.moving ? pal.primary : pal.success,
                    fontSize: 12)),
            Text(
                p == null
                    ? tr.waitingForGps
                    : tr.plusMinusMeters(num0(p.accuracy.round())),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ]),
        ]),
        Text(
            tr.rideExplain(num0(
                warnDistanceFor(p == null || p.speed < 0 ? 0 : p.speed)
                    .round())),
            style: TextStyle(color: pal.textMuted, fontSize: 12)),
        if (_gpsError != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_gpsError!,
                style: TextStyle(color: pal.danger, fontSize: 13)),
          ),
      ]),
    );
  }

  Widget _alertCard(RideHazard h) {
    final t = h.report.type;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: h.report.severity >= kHighRiskSeverity
            ? AppPalette.strongDanger
            : AppPalette.strongWarning,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Icon(Icons.warning_amber_rounded, color: pal.onStrong, size: 44),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                appSettings.isBangla
                    ? rideWarningBangla(t, h.meters)
                    : rideWarningEnglish(t, h.meters),
                style: TextStyle(
                    color: pal.onStrong,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            Text(tr.severityShort(num0(h.report.severity)),
                style: TextStyle(color: pal.onStrong, fontSize: 13)),
          ]),
        ),
      ]),
    );
  }

  Widget _upcomingCard() {
    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr.hazardsAhead,
            style: TextStyle(
                color: pal.text, fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(tr.rideNearbyCount(_upcoming.length, num0(_upcoming.length)),
            style: TextStyle(
                color: pal.text, fontSize: 14, fontWeight: FontWeight.bold)),
        if (hazardStore.activeHazards.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(tr.rideNoCached,
                style: TextStyle(color: pal.caution, fontSize: 13)),
          ),
        if (_upcoming.isEmpty)
          Text(
              _position == null
                  ? tr.waitingForGps
                  : tr.noHazardsAhead(num0(kRideUpcomingMeters.round())),
              style: TextStyle(color: pal.textMuted, fontSize: 13))
        else
          for (final h in _upcoming)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                Text(h.report.type.emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(h.report.type.label,
                      style: TextStyle(color: pal.text, fontSize: 14)),
                ),
                Text(tr.metersShort(num0(roundedMeters(h.meters))),
                    style: TextStyle(
                        color: h.meters <= kRideAlertMaxMeters
                            ? pal.warning
                            : pal.textMuted,
                        fontWeight: FontWeight.bold)),
              ]),
            ),
        Text(
            tr.rideSavedCount(num0(hazardStore.activeHazards.length),
                num0(_engine.warnedCount)),
            style: TextStyle(color: pal.textMuted, fontSize: 12)),
      ]),
    );
  }

  Widget _batteryCard() {
    final elapsed = DateTime.now().difference(_startedAt);
    final rate = batteryDrainPerHour(
        startLevel: _batteryStart, nowLevel: _batteryNow, elapsed: elapsed);
    final mins = elapsed.inMinutes;
    return _card(
      child: Row(children: [
        Icon(Icons.battery_charging_full_rounded, color: pal.success),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            _batteryStart < 0
                ? tr.batteryUnavailable
                : '${tr.batteryLine(num0(_batteryStart), num0(_batteryNow), num0(mins), rate == null ? tr.batteryEstimating : tr.batteryRate(num0(rate.round())))}\n${tr.batteryNote(num0(_modeSwitches))}',
            style: TextStyle(color: pal.textMuted, fontSize: 12),
          ),
        ),
      ]),
    );
  }

  /// লোকেশনের অবস্থা ও করণীয় (সবসময় দেখা যায়, চুপচাপ ব্যর্থ নয়)।
  Widget _locationBanner() {
    final p = _position;
    final (String text, Color color, Widget? action) = switch (_loc) {
      _Loc.checking => (tr.rideCheckingLocation, pal.textMuted, null),
      _Loc.serviceOff => (
          tr.rideLocServiceOff,
          pal.danger,
          _actionButton(tr.openSettings, Geolocator.openLocationSettings)
        ),
      _Loc.denied => (
          tr.rideLocDenied,
          pal.danger,
          _actionButton(tr.allowLocation, () => _start())
        ),
      _Loc.deniedForever => (
          tr.rideLocDeniedForever,
          pal.danger,
          _actionButton(tr.openSettings, Geolocator.openAppSettings)
        ),
      _Loc.waitingFix => (
          _noFixLong ? tr.rideNoFixYet : tr.waitingForGps,
          pal.warning,
          null
        ),
      _Loc.ok => p != null && p.accuracy > kReportMaxGpsAccuracyMeters
          ? (tr.rideGpsWeak(num0(p.accuracy.round())), pal.warning, null)
          : (tr.rideActive, pal.success, null),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: pal.tint(color),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(
                  _loc == _Loc.ok
                      ? Icons.gps_fixed_rounded
                      : _loc == _Loc.waitingFix || _loc == _Loc.checking
                          ? Icons.gps_not_fixed_rounded
                          : Icons.location_disabled_rounded,
                  color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text,
                    style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
            ]),
            if (action != null)
              Align(alignment: Alignment.centerRight, child: action),
          ]),
        ),
      ),
    );
  }

  Widget _actionButton(String label, Future<Object?> Function() onPressed) =>
      TextButton(
        onPressed: () => onPressed(),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        child: Text(label),
      );

  /// debug/profile build-এ: সব অবস্থা এক জায়গায় (release-এ কোডই বাদ)।
  Widget _debugPanel() {
    final p = _position;
    final hazards = hazardStore.activeHazards;
    double? nearest;
    if (p != null) {
      for (final h in hazards) {
        final d =
            metersBetween(p.latitude, p.longitude, h.latitude, h.longitude);
        if (nearest == null || d < nearest) nearest = d;
      }
    }
    final rows = {
      'permission':
          '${_permission?.name ?? '?'} · service ${_serviceOn ?? '?'} · state ${_loc.name}',
      'fix': p == null
          ? 'none'
          : '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)} ±${p.accuracy.round()} m',
      'speed': p == null
          ? '-'
          : '${(p.speed * 3.6).toStringAsFixed(1)} km/h (gps ${p.speed.toStringAsFixed(1)} m/s)',
      'heading': _headingNow == null
          ? 'unknown (need movement)'
          : '${_headingNow!.round()}° (gps course ${p?.heading.round() ?? '-'}°)',
      'warn distance':
          '${warnDistanceFor(p == null || p.speed < 0 ? 0 : p.speed).round()} m',
      'cached accepted hazards': '${hazards.length}',
      'nearest hazard': nearest == null ? '-' : '${nearest.round()} m',
      'warned this ride': '${_engine.warnedCount}',
      'GPS mode': _mode.name,
      'voice':
          '${_alerts.activeLanguage.locale}${_alerts.isUsingFallbackVoice ? ' (fallback)' : ''}',
      'last error': _lastError ?? _gpsError ?? '-',
    };
    final mono =
        TextStyle(color: pal.textMuted, fontSize: 12, fontFamily: 'Menlo');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.accent),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('DEBUG (not in release builds)', // debug-only
            style: TextStyle(color: pal.accent, fontWeight: FontWeight.bold)),
        for (final e in rows.entries) Text('${e.key}: ${e.value}', style: mono),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: p == null ? null : _createTestHazard,
            icon: const Icon(Icons.add_location_alt_rounded),
            label: const Text('Create a test hazard 150 m ahead'), // debug-only
          ),
          OutlinedButton.icon(
            onPressed: _removeTestHazards,
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Remove test hazards'), // debug-only
          ),
        ]),
      ]),
    );
  }

  /// Debug: চলার দিকে (দিক জানা না থাকলে উত্তরে) ১৫০ মিটার সামনে একটি গৃহীত খোলা ম্যানহোল —
  /// শুধু এই ফোনে (DEMO-, sync হয় না)।
  void _createTestHazard() {
    final p = _position!;
    final at = offsetPoint(p.latitude, p.longitude, _headingNow ?? 0, 150);
    hazardStore.loadDemoData([
      HazardReport(
        id: '${kDemoIdPrefix}RIDE-${DateTime.now().millisecondsSinceEpoch}',
        type: HazardType.openManhole,
        severity: 5,
        confidence: 0.9,
        latitude: at.lat,
        longitude: at.lng,
        timestamp: DateTime.now(),
        status: ComplaintStatus.inProgress,
        reporterId: 'demo',
        address: 'Test hazard (debug)', // debug-only
      ),
    ]);
  }

  void _removeTestHazards() => hazardStore.removeReports([
        for (final r in hazardStore.all)
          if (r.id.startsWith('${kDemoIdPrefix}RIDE-')) r.id
      ]);

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: pal.surface, borderRadius: BorderRadius.circular(14)),
        child: child,
      );
}
