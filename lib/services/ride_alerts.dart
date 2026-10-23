import 'dart:math';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import 'report_integrity.dart';

// Ride mode: ক্যামেরা ছাড়া, শুধু GPS ও ফোনে রাখা গৃহীত হ্যাজার্ড দিয়ে "সামনে হ্যাজার্ড"
// সতর্কতা। UI ছাড়া, তাই টেস্ট করা সহজ।

/// উত্তর থেকে ঘড়ির কাঁটার দিকে [0, 360) ডিগ্রি।
double bearingDegrees(double lat1, double lng1, double lat2, double lng2) {
  final p1 = lat1 * pi / 180, p2 = lat2 * pi / 180;
  final dl = (lng2 - lng1) * pi / 180;
  final y = sin(dl) * cos(p2);
  final x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

/// দুই দিকের মধ্যে ছোট কোণ [0, 180]।
double angleBetween(double a, double b) {
  final d = (a - b).abs() % 360;
  return d > 180 ? 360 - d : d;
}

/// গতি (m/s) অনুযায়ী সতর্ক করার দূরত্ব।
double warnDistanceFor(double speedMps) => (speedMps * kRideAlertLeadSeconds)
    .clamp(kRideAlertMinMeters, kRideAlertMaxMeters)
    .toDouble();

/// চলার দিক: যথেষ্ট গতিতে GPS-এর course, নইলে শেষ ~৮ মিটার সরে যাওয়া থেকে।
class HeadingTracker {
  double? _anchorLat, _anchorLng;
  double? heading;

  double? update(
      {required double lat,
      required double lng,
      double? gpsCourse,
      double speedMps = 0}) {
    if (gpsCourse != null &&
        gpsCourse >= 0 &&
        speedMps >= kRideMinSpeedForCourse) {
      heading = gpsCourse % 360;
      _anchorLat = lat;
      _anchorLng = lng;
      return heading;
    }
    if (_anchorLat == null) {
      _anchorLat = lat;
      _anchorLng = lng;
      return heading;
    }
    if (metersBetween(_anchorLat!, _anchorLng!, lat, lng) >=
        kRideHeadingMinMove) {
      heading = bearingDegrees(_anchorLat!, _anchorLng!, lat, lng);
      _anchorLat = lat;
      _anchorLng = lng;
    }
    return heading;
  }
}

class RideHazard {
  final HazardReport report;
  final double meters;

  /// চলার দিক থেকে কত ডিগ্রি সরে (দিক জানা না থাকলে null)।
  final double? offAngle;
  const RideHazard(this.report, this.meters, this.offAngle);
}

/// প্রতি রাইডে একটি; প্রতিটি হ্যাজার্ডে সর্বোচ্চ একবার সতর্কতা।
class RideAlertEngine {
  final Set<String> _warned = {};
  int get warnedCount => _warned.length;

  ({List<RideHazard> alerts, List<RideHazard> upcoming}) update({
    required double lat,
    required double lng,
    required double? heading,
    required double speedMps,
    required Iterable<HazardReport> hazards,
  }) {
    final warnAt = warnDistanceFor(speedMps);
    final alerts = <RideHazard>[], upcoming = <RideHazard>[];
    for (final r in hazards) {
      if (!r.isOnMap) continue; // শুধু officer-গৃহীত, মেরামত-বাকি
      final d = metersBetween(lat, lng, r.latitude, r.longitude);
      if (d > kRideUpcomingMeters) continue;
      final off = heading == null
          ? null
          : angleBetween(
              heading, bearingDegrees(lat, lng, r.latitude, r.longitude));
      final h = RideHazard(r, d, off);
      final ahead =
          off == null ? d <= kRideNearMeters : off <= kRideAheadHalfAngle;
      if (ahead && d <= warnAt && _warned.add(r.id)) alerts.add(h);
      if (off == null || off <= kRideUpcomingHalfAngle) upcoming.add(h);
    }
    alerts.sort((a, b) => a.meters.compareTo(b.meters));
    upcoming.sort((a, b) => a.meters.compareTo(b.meters));
    return (
      alerts: alerts,
      upcoming: upcoming.take(kRideUpcomingShown).toList()
    );
  }
}

/// ঘোষণার জন্য দূরত্ব: ২০০-এর নিচে ১০ মিটারে, তার বেশি ৫০ মিটারে গোল।
int roundedMeters(double m) =>
    m < 200 ? max(10, (m / 10).round() * 10) : (m / 50).round() * 50;

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
String banglaNumber(int n) =>
    n.toString().split('').map((c) => _bnDigits[int.parse(c)]).join();

String _bnHazard(HazardType t) => switch (t) {
      HazardType.openManhole => "খোলা ম্যানহোল",
      HazardType.severePothole => "বড় গর্ত",
      HazardType.waterloggedRoad => "জলাবদ্ধতা",
      HazardType.roadCrack => "রাস্তায় ফাটল",
      HazardType.unknown => "বিপদ",
    };

String _enHazard(HazardType t) => switch (t) {
      HazardType.openManhole => "Open manhole",
      HazardType.severePothole => "Large pothole",
      HazardType.waterloggedRoad => "Waterlogging",
      HazardType.roadCrack => "Road crack",
      HazardType.unknown => "Hazard",
    };

/// "সামনে ১৫০ মিটারে খোলা ম্যানহোল"
String rideWarningBangla(HazardType t, double meters) =>
    "সামনে ${banglaNumber(roundedMeters(meters))} মিটারে ${_bnHazard(t)}";

/// "Open manhole in 150 metres"
String rideWarningEnglish(HazardType t, double meters) =>
    "${_enHazard(t)} in ${roundedMeters(meters)} metres";

/// ব্যাটারি খরচের হার (%/ঘণ্টা); কমপক্ষে ৫ মিনিট ও ১% কমার আগে null।
double? batteryDrainPerHour(
    {required int startLevel,
    required int nowLevel,
    required Duration elapsed}) {
  if (startLevel < 0 || nowLevel < 0) return null;
  if (elapsed < const Duration(minutes: 5)) return null;
  final drop = startLevel - nowLevel;
  if (drop <= 0) return 0;
  return drop / (elapsed.inSeconds / 3600);
}

/// [lat],[lng] থেকে [bearing] দিকে [meters] দূরের বিন্দু (পরীক্ষার হ্যাজার্ড বসাতে)।
({double lat, double lng}) offsetPoint(
    double lat, double lng, double bearing, double meters) {
  const r = 6371000.0;
  final d = meters / r, b = bearing * pi / 180;
  final p1 = lat * pi / 180, l1 = lng * pi / 180;
  final p2 = asin(sin(p1) * cos(d) + cos(p1) * sin(d) * cos(b));
  final l2 = l1 + atan2(sin(b) * sin(d) * cos(p1), cos(d) - sin(p1) * sin(p2));
  return (lat: p2 * 180 / pi, lng: l2 * 180 / pi);
}
