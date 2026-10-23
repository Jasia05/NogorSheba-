import 'dart:math';
import 'dart:ui' show Rect;

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../l10n/l10n.dart';

/// হ্যাজার্ডের severity (1–5), টাইপ ও বক্সের আকার/অবস্থান থেকে।
///
/// সূত্র (box = upright ফ্রেমের 0..1 অনুপাতে):
///   size      = clamp(√(box area) / √kSeverityFullSizeArea, 0, 1)
///               (√ ব্যবহার করায় area-র বদলে প্রস্থ/উচ্চতার মতো বাড়ে)
///   proximity = clamp((box bottom − 0.5) / 0.5, 0, 1)
///               (বক্সের নিচের প্রান্ত ফ্রেমের নিচের অর্ধেকে যত নিচে, তত গাড়ির কাছে)
///   score     = base(type) − kSeverityDistantPenalty
///               + kSeveritySizeWeight × size
///               + kSeverityProximityWeight × proximity
///   severity  = round(score), 1..5-এ clamp
///
/// ডিফল্ট মানে পরিসর: Open Manhole 4–5, Severe Pothole 3–5,
/// Waterlogged Road 3–4, Road Crack 2–3।
/// বক্স না থাকলে severity = round(base)। অজানা টাইপ (manual review) = 0 (unrated)।
int computeSeverity(HazardType type, {Rect? box}) =>
    assessSeverity(type, box: box).severity;

/// Severity ও তার সহজ ব্যাখ্যা (রিপোর্ট স্ক্রিনে "কেন" দেখাতে)।
class SeverityAssessment {
  final int severity;
  final String explanation;
  const SeverityAssessment(this.severity, this.explanation);
}

/// 0 → "Unrated", 1 → "Very low" … 5 → "Critical"।
String severityLevelName(int severity) => [
      tr.sevUnrated,
      tr.sevVeryLow,
      tr.sevLow,
      tr.sevMedium,
      tr.sevHigh,
      tr.sevCritical,
    ][severity.clamp(0, 5)];

SeverityAssessment assessSeverity(HazardType type, {Rect? box}) {
  final base = kSeverityBaseScore[type];
  if (base == null) {
    return SeverityAssessment(0, tr.sevNotRated);
  }
  if (box == null) {
    final s = base.round().clamp(1, 5);
    return SeverityAssessment(
        s, tr.sevBase(type.label, base.toStringAsFixed(1)));
  }

  final area = max(0.0, box.width) * max(0.0, box.height);
  final size = (sqrt(area) / sqrt(kSeverityFullSizeArea)).clamp(0.0, 1.0);
  final proximity = ((box.bottom - 0.5) / 0.5).clamp(0.0, 1.0);
  final sizePts = kSeveritySizeWeight * size;
  final nearPts = kSeverityProximityWeight * proximity;
  final score = base - kSeverityDistantPenalty + sizePts + nearPts;
  final severity = score.round().clamp(1, 5);

  final parts = [
    tr.sevBase(type.label, base.toStringAsFixed(1)),
    tr.sevCovers(num0((area * 100).round()), sizePts.toStringAsFixed(1)),
    if (nearPts >= 0.05) tr.sevClose(nearPts.toStringAsFixed(1)) else tr.sevFar,
  ];
  return SeverityAssessment(severity, parts.join(' · '));
}
