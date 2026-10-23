import 'hazard_model.dart';

/// ড্যাশক্যামে confirm হওয়া একটি ডিটেকশন — শুধু মনে করিয়ে দেওয়ার জন্য।
/// এটা রিপোর্ট নয়: sync হয় না, ম্যাপে দেখায় না। ব্যবহারকারী চাইলে "Report this" দিয়ে রিপোর্ট করেন।
class RecentDetection {
  final String id;
  final DateTime time;
  final HazardType type;
  final int severity;
  final double confidence;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;

  /// GPS গতি (km/h), জানা থাকলে।
  final double? speedKmh;
  String? photoPath;
  final List<AiDetection> detections;

  RecentDetection({
    required this.id,
    required this.time,
    required this.type,
    required this.severity,
    required this.confidence,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    this.speedKmh,
    this.photoPath,
    this.detections = const [],
  });

  bool get hasLocation => latitude != null && longitude != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'time': time.toIso8601String(),
        'type': type.name,
        'severity': severity,
        'confidence': confidence,
        'latitude': latitude,
        'longitude': longitude,
        'gpsAccuracy': gpsAccuracy,
        'speedKmh': speedKmh,
        'photoPath': photoPath,
        'detections': [for (final d in detections) d.toJson()],
      };

  factory RecentDetection.fromJson(Map<String, dynamic> j) => RecentDetection(
        id: j['id'] as String,
        time: DateTime.parse(j['time'] as String),
        type: HazardType.values.firstWhere((t) => t.name == j['type'],
            orElse: () => HazardType.unknown),
        severity: (j['severity'] as num).toInt(),
        confidence: (j['confidence'] as num).toDouble(),
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        gpsAccuracy: (j['gpsAccuracy'] as num?)?.toDouble(),
        speedKmh: (j['speedKmh'] as num?)?.toDouble(),
        photoPath: j['photoPath'] as String?,
        detections: [
          for (final d in (j['detections'] as List?) ?? const [])
            AiDetection.fromJson(d as Map),
        ],
      );
}
