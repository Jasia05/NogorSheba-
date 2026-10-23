import '../models/hazard_model.dart';
import 'detector_worker.dart' show Recognition;
import 'severity.dart';

/// ছবিতে AI-র সিদ্ধান্ত: প্রধান টাইপ, তার severity (ব্যাখ্যাসহ) ও সব ডিটেকশন।
class AiAssessment {
  final HazardType type;
  final Recognition main;
  final SeverityAssessment severity;

  /// পরিচিত লেবেলের সব ডিটেকশন (রিপোর্টে সংরক্ষণ হয়)।
  final List<Recognition> all;

  const AiAssessment(this.type, this.main, this.severity, this.all);

  double get confidence => main.score;
}

/// ছবির ডিটেকশন থেকে সিদ্ধান্ত। কিছু না পেলে (বা শুধু অজানা লেবেল) null —
/// তখন কোনো ক্যাটাগরি বা severity দেখানো হয় না।
/// একাধিক হলে সবচেয়ে বেশি severity-র ডিটেকশন প্রধান; সমান হলে বেশি confidence।
AiAssessment? assessPhotoDetections(List<Recognition> detections) {
  Recognition? best;
  HazardType? bestType;
  SeverityAssessment? bestSeverity;
  final known = <Recognition>[];
  for (final r in detections) {
    final type = hazardTypeFromModelLabel(r.label);
    if (type == null) continue;
    known.add(r);
    final sev = assessSeverity(type, box: r.rect);
    if (best == null ||
        sev.severity > bestSeverity!.severity ||
        (sev.severity == bestSeverity.severity && r.score > best.score)) {
      best = r;
      bestType = type;
      bestSeverity = sev;
    }
  }
  if (best == null) return null;
  return AiAssessment(bestType!, best, bestSeverity!, known);
}

AiDetection toAiDetection(Recognition r) =>
    AiDetection(r.label, r.score, r.x, r.y, r.w, r.h);
