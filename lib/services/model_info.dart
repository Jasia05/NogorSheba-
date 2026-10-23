import 'dart:convert';

import 'package:flutter/services.dart';

import '../config/app_constants.dart';
import '../l10n/l10n.dart';

/// একটি ক্লাসের (বা সব মিলিয়ে) ট্রেনিং মেট্রিক্স।
class ClassMetrics {
  final double precision, recall, mAP50, mAP50_95;
  const ClassMetrics(this.precision, this.recall, this.mAP50, this.mAP50_95);

  static ClassMetrics? fromJson(Object? j) {
    if (j is! Map) return null;
    double v(String k) => (j[k] as num?)?.toDouble() ?? double.nan;
    return ClassMetrics(v('precision'), v('recall'), v('mAP50'), v('mAP50_95'));
  }
}

/// assets/models/model_metrics.json (tools/metrics_to_json.py তৈরি করে)।
class ModelMetrics {
  final bool placeholder;
  final String? source, model, generatedAt;
  final ClassMetrics? overall;

  /// labels.txt-এর নাম → মেট্রিক্স (null = ভ্যালিডেশনে এই ক্লাসের বক্স ছিল না)।
  final Map<String, ClassMetrics?> classes;
  final List<String> notes;

  const ModelMetrics({
    required this.placeholder,
    this.source,
    this.model,
    this.generatedAt,
    this.overall,
    this.classes = const {},
    this.notes = const [],
  });

  factory ModelMetrics.fromJson(Map<String, dynamic> j) => ModelMetrics(
        placeholder: j['placeholder'] as bool? ?? true,
        source: j['source'] as String?,
        model: j['model'] as String?,
        generatedAt: j['generatedAt'] as String?,
        overall: ClassMetrics.fromJson(j['overall']),
        classes: {
          for (final e in ((j['classes'] as Map?) ?? const {}).entries)
            e.key as String: ClassMetrics.fromJson(e.value),
        },
        notes: [for (final n in (j['notes'] as List?) ?? const []) '$n'],
      );

  static Future<ModelMetrics> load({AssetBundle? bundle}) async {
    try {
      final text = await (bundle ?? rootBundle).loadString(kModelMetricsAsset);
      return ModelMetrics.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      return const ModelMetrics(placeholder: true);
    }
  }
}

/// মডেলের জানা দুর্বলতা — ব্যবহারকারীকে সৎভাবে জানানো।
List<String> modelKnownWeaknesses() => [
      tr.weakCracks,
      tr.weakCurtains,
      tr.weakNight,
      tr.weakTypes,
      tr.weakTestSet,
    ];
