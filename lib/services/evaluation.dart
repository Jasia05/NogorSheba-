import 'dart:math';

import '../models/hazard_model.dart';
import 'detector_worker.dart' show Recognition;
import 'report_assessment.dart';

// প্রজেক্ট রিপোর্টের মূল্যায়ন: মাঠ-পরীক্ষা, পারফরম্যান্স বেঞ্চমার্ক ও SUS জরিপ।
// UI ছাড়া, টেস্টযোগ্য। CSV ফাইল tools/field_eval.py ও tools/sus_summary.py পড়ে।

/// CSV-এর একটি ঘর (কমা, উদ্ধৃতি বা নতুন লাইন থাকলে উদ্ধৃতির ভেতরে)।
String csvCell(Object? v) {
  final s = v == null ? '' : '$v';
  return s.contains(RegExp(r'[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;
}

String toCsv(List<String> header, Iterable<List<Object?>> rows) => [
      header.map(csvCell).join(','),
      for (final r in rows) r.map(csvCell).join(','),
    ].join('\n');

/// মাঠ-পরীক্ষার একটি ছবি: আসলে কী আছে (মানুষ চিহ্নিত), AI কী বলেছে, কত দ্রুত, কোথায়।
class FieldTestRecord {
  final String id;
  final DateTime at;

  /// HazardType-এর নাম, অথবা 'none'।
  final String groundTruth;

  /// অ্যাপের থ্রেশহোল্ডে AI-র সিদ্ধান্ত (HazardType-এর নাম বা 'none')।
  final String predicted;
  final double confidence;

  /// কম থ্রেশহোল্ডে (≥ [rawThreshold]) সব ডিটেকশন — পরে অন্য থ্রেশহোল্ডে আবার হিসাবের জন্য।
  final List<AiDetection> detections;
  final double inferenceMs, preprocessMs;
  final double? latitude, longitude, gpsAccuracy;

  /// 'day' বা 'night'।
  final String lighting;
  final double brightness;
  final String modelVersion, delegate;
  final double threshold, rawThreshold;
  final String? photoPath;

  const FieldTestRecord({
    required this.id,
    required this.at,
    required this.groundTruth,
    required this.predicted,
    required this.confidence,
    required this.detections,
    required this.inferenceMs,
    required this.preprocessMs,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    required this.lighting,
    required this.brightness,
    required this.modelVersion,
    required this.delegate,
    required this.threshold,
    required this.rawThreshold,
    this.photoPath,
  });

  bool get correct => groundTruth == predicted;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at.toIso8601String(),
        'groundTruth': groundTruth,
        'predicted': predicted,
        'confidence': confidence,
        'detections': [for (final d in detections) d.toJson()],
        'inferenceMs': inferenceMs,
        'preprocessMs': preprocessMs,
        'latitude': latitude,
        'longitude': longitude,
        'gpsAccuracy': gpsAccuracy,
        'lighting': lighting,
        'brightness': brightness,
        'modelVersion': modelVersion,
        'delegate': delegate,
        'threshold': threshold,
        'rawThreshold': rawThreshold,
        'photoPath': photoPath,
      };

  factory FieldTestRecord.fromJson(Map j) => FieldTestRecord(
        id: j['id'] as String,
        at: DateTime.parse(j['at'] as String),
        groundTruth: j['groundTruth'] as String,
        predicted: j['predicted'] as String,
        confidence: (j['confidence'] as num).toDouble(),
        detections: [
          for (final d in j['detections'] as List? ?? const [])
            AiDetection.fromJson(d as Map)
        ],
        inferenceMs: (j['inferenceMs'] as num).toDouble(),
        preprocessMs: (j['preprocessMs'] as num? ?? 0).toDouble(),
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        gpsAccuracy: (j['gpsAccuracy'] as num?)?.toDouble(),
        lighting: j['lighting'] as String,
        brightness: (j['brightness'] as num? ?? 0).toDouble(),
        modelVersion: j['modelVersion'] as String,
        delegate: j['delegate'] as String,
        threshold: (j['threshold'] as num).toDouble(),
        rawThreshold: (j['rawThreshold'] as num).toDouble(),
        photoPath: j['photoPath'] as String?,
      );

  static const csvHeader = [
    'id',
    'timestamp',
    'ground_truth',
    'predicted',
    'confidence',
    'correct',
    'detections',
    'inference_ms',
    'preprocess_ms',
    'latitude',
    'longitude',
    'gps_accuracy_m',
    'lighting',
    'brightness',
    'threshold',
    'raw_threshold',
    'model_version',
    'delegate',
  ];

  /// detections: "label:score:x:y:w:h" ; দিয়ে আলাদা (field_eval.py পড়ে)।
  List<Object?> toCsvRow() => [
        id,
        at.toIso8601String(),
        groundTruth,
        predicted,
        confidence.toStringAsFixed(4),
        correct ? 1 : 0,
        detections
            .map((d) => [
                  d.label,
                  d.score.toStringAsFixed(4),
                  d.x.toStringAsFixed(4),
                  d.y.toStringAsFixed(4),
                  d.w.toStringAsFixed(4),
                  d.h.toStringAsFixed(4),
                ].join(':'))
            .join(';'),
        inferenceMs.toStringAsFixed(2),
        preprocessMs.toStringAsFixed(2),
        latitude?.toStringAsFixed(6),
        longitude?.toStringAsFixed(6),
        gpsAccuracy?.toStringAsFixed(1),
        lighting,
        brightness.toStringAsFixed(3),
        threshold,
        rawThreshold,
        modelVersion,
        delegate,
      ];
}

/// অ্যাপের নিয়মেই সিদ্ধান্ত: [threshold]-এর উপরের ডিটেকশনের মধ্যে সবচেয়ে গুরুতরটি।
({String type, double confidence}) predictFromDetections(
    List<Recognition> detections, double threshold) {
  final a = assessPhotoDetections([
    for (final r in detections)
      if (r.score >= threshold) r
  ]);
  return a == null
      ? (type: 'none', confidence: 0.0)
      : (type: a.type.name, confidence: a.confidence);
}

/// ছবির উজ্জ্বলতা ও সময় থেকে দিন/রাত অনুমান (ব্যবহারকারী বদলাতে পারেন)।
String guessLighting(double brightness, DateTime at) {
  final daytime = at.hour >= 6 && at.hour < 18;
  if (brightness < 0.18) return 'night';
  return daytime || brightness > 0.35 ? 'day' : 'night';
}

/// সময়ের হিসাব (ms)।
class TimingSummary {
  final int count;
  final double average, min, max, p95;
  const TimingSummary(this.count, this.average, this.min, this.max, this.p95);

  double get fps => average == 0 ? 0 : 1000 / average;

  static TimingSummary? of(List<double> ms) {
    if (ms.isEmpty) return null;
    final s = [...ms]..sort();
    final i = ((0.95 * (s.length - 1))).round();
    return TimingSummary(
        s.length, s.reduce((a, b) => a + b) / s.length, s.first, s.last, s[i]);
  }
}

/// একটি বেঞ্চমার্ক: 'frames' (১০০ ফ্রেম) বা 'battery' (৫ মিনিটের ড্যাশক্যাম)।
class BenchmarkRecord {
  final DateTime at;
  final String kind;
  final int runs;
  final double avgMs, minMs, maxMs, p95Ms, fps;
  final String delegate, modelVersion, device;
  final int? batteryStart, batteryEnd;
  final double? minutes;

  const BenchmarkRecord({
    required this.at,
    required this.kind,
    required this.runs,
    required this.avgMs,
    required this.minMs,
    required this.maxMs,
    required this.p95Ms,
    required this.fps,
    required this.delegate,
    required this.modelVersion,
    required this.device,
    this.batteryStart,
    this.batteryEnd,
    this.minutes,
  });

  /// প্রতি ঘণ্টায় ব্যাটারি খরচ (%), জানা থাকলে।
  double? get batteryPerHour {
    final s = batteryStart, e = batteryEnd, m = minutes;
    if (s == null || e == null || m == null || m <= 0 || s < 0 || e < 0) {
      return null;
    }
    return (s - e) / (m / 60);
  }

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'kind': kind,
        'runs': runs,
        'avgMs': avgMs,
        'minMs': minMs,
        'maxMs': maxMs,
        'p95Ms': p95Ms,
        'fps': fps,
        'delegate': delegate,
        'modelVersion': modelVersion,
        'device': device,
        'batteryStart': batteryStart,
        'batteryEnd': batteryEnd,
        'minutes': minutes,
      };

  factory BenchmarkRecord.fromJson(Map j) => BenchmarkRecord(
        at: DateTime.parse(j['at'] as String),
        kind: j['kind'] as String,
        runs: (j['runs'] as num).toInt(),
        avgMs: (j['avgMs'] as num).toDouble(),
        minMs: (j['minMs'] as num).toDouble(),
        maxMs: (j['maxMs'] as num).toDouble(),
        p95Ms: (j['p95Ms'] as num).toDouble(),
        fps: (j['fps'] as num).toDouble(),
        delegate: j['delegate'] as String,
        modelVersion: j['modelVersion'] as String,
        device: j['device'] as String,
        batteryStart: (j['batteryStart'] as num?)?.toInt(),
        batteryEnd: (j['batteryEnd'] as num?)?.toInt(),
        minutes: (j['minutes'] as num?)?.toDouble(),
      );

  static const csvHeader = [
    'timestamp',
    'kind',
    'runs',
    'avg_ms',
    'min_ms',
    'max_ms',
    'p95_ms',
    'fps',
    'delegate',
    'battery_start_pct',
    'battery_end_pct',
    'minutes',
    'battery_pct_per_hour',
    'model_version',
    'device',
  ];

  List<Object?> toCsvRow() => [
        at.toIso8601String(),
        kind,
        runs,
        avgMs.toStringAsFixed(2),
        minMs.toStringAsFixed(2),
        maxMs.toStringAsFixed(2),
        p95Ms.toStringAsFixed(2),
        fps.toStringAsFixed(1),
        delegate,
        batteryStart,
        batteryEnd,
        minutes?.toStringAsFixed(1),
        batteryPerHour?.toStringAsFixed(1),
        modelVersion,
        device,
      ];
}

/// System Usability Scale: ১০টি প্রশ্ন, প্রতিটি ১–৫।
/// বিজোড় প্রশ্ন (ইতিবাচক): উত্তর − ১; জোড় (নেতিবাচক): ৫ − উত্তর; যোগফল × ২.৫ = ০–১০০।
double susScore(List<int> answers) {
  if (answers.length != 10 || answers.any((a) => a < 1 || a > 5)) {
    throw ArgumentError('SUS needs 10 answers from 1 to 5');
  }
  var sum = 0;
  for (var i = 0; i < 10; i++) {
    sum += i.isEven ? answers[i] - 1 : 5 - answers[i];
  }
  return sum * 2.5;
}

/// Bangor et al. (2009) অনুযায়ী বিশেষণ।
String susAdjective(double score) => score >= 85
    ? 'Excellent'
    : score >= 71
        ? 'Good'
        : score >= 51
            ? 'OK'
            : score >= 39
                ? 'Poor'
                : 'Awful';

class SusResponse {
  final String participant;
  final DateTime at;
  final String language;
  final List<int> answers;
  const SusResponse(this.participant, this.at, this.language, this.answers);

  double get score => susScore(answers);

  Map<String, dynamic> toJson() => {
        'participant': participant,
        'at': at.toIso8601String(),
        'language': language,
        'answers': answers,
      };

  factory SusResponse.fromJson(Map j) => SusResponse(
        j['participant'] as String,
        DateTime.parse(j['at'] as String),
        j['language'] as String,
        [for (final a in j['answers'] as List) (a as num).toInt()],
      );

  static const csvHeader = [
    'participant',
    'timestamp',
    'language',
    'q1',
    'q2',
    'q3',
    'q4',
    'q5',
    'q6',
    'q7',
    'q8',
    'q9',
    'q10',
    'sus_score',
  ];

  List<Object?> toCsvRow() =>
      [participant, at.toIso8601String(), language, ...answers, score];
}

/// গড় ও আদর্শ বিচ্যুতি (জরিপের সারাংশ)।
({double mean, double sd}) meanSd(List<double> v) {
  if (v.isEmpty) return (mean: 0, sd: 0);
  final mean = v.reduce((a, b) => a + b) / v.length;
  if (v.length < 2) return (mean: mean, sd: 0);
  final sd = sqrt(
      v.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) /
          (v.length - 1));
  return (mean: mean, sd: sd);
}
