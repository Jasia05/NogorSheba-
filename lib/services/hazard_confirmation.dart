import 'dart:collection';

import 'dart:ui' show Rect;

import '../config/app_constants.dart';
import '../models/hazard_model.dart';

/// ভুল অ্যালার্ম কমাতে: একটি টাইপ শেষ [window] ফ্রেমের অন্তত [minHits]-এ
/// দেখা গেলে তবেই "confirmed"।
class DetectionConfirmer {
  final int window;
  final int minHits;
  final _history = ListQueue<Set<HazardType>>();

  DetectionConfirmer({
    this.window = kConfirmWindowFrames,
    this.minHits = kConfirmMinHits,
  });

  /// প্রতিটি প্রসেস করা ফ্রেমে একবার; বর্তমানে confirmed টাইপগুলো ফেরত দেয়।
  Set<HazardType> addFrame(Set<HazardType> detected) {
    _history.addLast(detected);
    if (_history.length > window) _history.removeFirst();
    return {
      for (final type in HazardType.values)
        if (_history.where((f) => f.contains(type)).length >= minHits) type,
    };
  }

  void reset() => _history.clear();
}

/// প্রতি টাইপে অডিও অ্যালার্টের cooldown।
class AlertCooldown {
  final Duration cooldown;
  final Map<HazardType, DateTime> _last = {};

  AlertCooldown({this.cooldown = kAlertCooldown});

  /// cooldown পার হয়ে থাকলে true দিয়ে সময় রেকর্ড করে; না হলে false।
  bool tryAcquire(HazardType type, DateTime now) {
    final last = _last[type];
    if (last != null && now.difference(last) < cooldown) return false;
    _last[type] = now;
    return true;
  }
}

/// Open Manhole সবসময়, অন্যগুলো severity ≥ kHighRiskSeverity হলে উচ্চ ঝুঁকি।
bool isHighRiskHazard(HazardType type, int severity) =>
    type == HazardType.openManhole || severity >= kHighRiskSeverity;

/// ড্যাশক্যামের জন্য সহজ যুক্তি-যাচাই (box = upright ফ্রেমের 0..1 অনুপাতে):
/// কেন্দ্র উপরের kIgnoreTopFraction অংশে (আকাশ/ভবন) বা বক্স ফ্রেমের
/// kMaxBoxAreaFraction-এর বেশি জুড়ে থাকলে রাস্তার হ্যাজার্ড নয় ধরে বাদ।
bool passesDashcamSanityFilter(Rect box) =>
    box.center.dy >= kIgnoreTopFraction &&
    box.width * box.height <= kMaxBoxAreaFraction;

/// অ্যালার্ট/সেভের যোগ্য: যথেষ্ট confidence এবং sanity filter পাস।
bool isAlertEligible(double score, Rect box) =>
    score >= kAlertConfidenceThreshold && passesDashcamSanityFilter(box);
