import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/recent_detection.dart';
import 'hazard_store.dart';
import 'recent_detections_store.dart';

/// আগের ভার্সনে ড্যাশক্যাম নিজে থেকে যে রিপোর্ট বানাত (source = dashcam), সেগুলো
/// "Recent detections"-এ সরিয়ে রিপোর্ট স্টোর থেকে মুছে ফেলা। ছবি থাকলে সাথে যায়।
/// বারবার চালালেও সমস্যা নেই। কতগুলো সরানো হলো তা ফেরত দেয়।
Future<int> moveLegacyDashcamReportsToRecent(
    HazardStore reports, RecentDetectionsStore recent) async {
  final legacy = reports.legacyDashcamReports;
  if (legacy.isEmpty) return 0;
  final existing = recent.items.map((d) => d.id).toSet();
  for (final r in legacy) {
    if (existing.contains(r.id)) continue;
    Uint8List? jpeg;
    final photo = r.photoPath;
    if (photo != null) {
      try {
        final f = File(photo);
        if (await f.exists()) {
          jpeg = await f.readAsBytes();
          await f.delete();
        }
      } catch (e) {
        debugPrint("Legacy photo move failed for ${r.id}: $e");
      }
    }
    await recent.add(
      RecentDetection(
        id: r.id,
        time: r.timestamp,
        type: r.type,
        severity: r.severity,
        confidence: r.confidence,
        latitude: r.latitude,
        longitude: r.longitude,
        gpsAccuracy: r.gpsAccuracy,
        detections: r.allDetections,
      ),
      jpeg: jpeg,
    );
  }
  reports.removeReports(legacy.map((r) => r.id));
  debugPrint(
      "ℹ️ Moved ${legacy.length} old dashcam report(s) to Recent detections");
  return legacy.length;
}
