import 'dart:typed_data';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../models/recent_detection.dart';
import '../state/recent_detections_store.dart';
import 'hazard_confirmation.dart';

/// ড্যাশক্যামে confirm হওয়া হ্যাজার্ড "Recent detections"-এ রাখে — কোনো রিপোর্ট বানায় না।
/// (ইচ্ছা করেই HazardStore-এর কোনো রেফারেন্স নেই: রিপোর্ট শুধু ব্যবহারকারী Submit করলেই হয়।)
class DashcamRecorder {
  DashcamRecorder(this._recent, {Duration cooldown = kRecentDetectionCooldown})
      : _cooldown = AlertCooldown(cooldown: cooldown);

  final RecentDetectionsStore _recent;
  final AlertCooldown _cooldown;

  /// Confirm হওয়া হ্যাজার্ড; একই টাইপ cooldown-এর মধ্যে আবার এলে বাদ।
  /// রেকর্ড হলে নতুন আইটেম, না হলে null।
  Future<RecentDetection?> onConfirmed({
    required HazardType type,
    required int severity,
    required double confidence,
    required List<AiDetection> detections,
    double? latitude,
    double? longitude,
    double? gpsAccuracy,
    double? speedKmh,
    Future<Uint8List> Function()? snapshot,
    DateTime? now,
  }) async {
    final t = now ?? DateTime.now();
    if (!_cooldown.tryAcquire(type, t)) return null;
    Uint8List? jpeg;
    try {
      jpeg = await snapshot?.call();
    } catch (_) {}
    return _recent.add(
      RecentDetection(
        id: HazardReport.generateId('RECENT'),
        time: t,
        type: type,
        severity: severity,
        confidence: confidence,
        latitude: latitude,
        longitude: longitude,
        gpsAccuracy: gpsAccuracy,
        speedKmh: speedKmh,
        detections: detections,
      ),
      jpeg: jpeg,
    );
  }
}
