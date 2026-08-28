enum HazardType { severePothole, openManhole, waterloggedRoad, roadCrack }

class HazardReport {
  final String id;
  final HazardType type;
  final int severity; // 1 to 5
  final double confidence; // e.g. 0.94
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  bool isSynced;

  HazardReport({
    required this.id,
    required this.type,
    required this.severity,
    required this.confidence,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.isSynced = false,
  });

  String get typeName {
    switch (type) {
      case HazardType.severePothole:
        return "Severe Pothole";
      case HazardType.openManhole:
        return "Open Manhole";
      case HazardType.waterloggedRoad:
        return "Waterlogged Road";
      case HazardType.roadCrack:
        return "Road Crack";
    }
  }
}

// স্যারের সামনে ডেমো দেখানোর জন্য কিছু ডামি ডেটা (Dhaka Coordinates)
List<HazardReport> dummyHazards = [
  HazardReport(
    id: "REP-101",
    type: HazardType.openManhole,
    severity: 5,
    confidence: 0.96,
    latitude: 23.8103,
    longitude: 90.4125,
    timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
    isSynced: false,
  ),
  HazardReport(
    id: "REP-102",
    type: HazardType.severePothole,
    severity: 4,
    confidence: 0.89,
    latitude: 23.8150,
    longitude: 90.4180,
    timestamp: DateTime.now().subtract(const Duration(hours: 1)),
    isSynced: true,
  ),
  HazardReport(
    id: "REP-103",
    type: HazardType.waterloggedRoad,
    severity: 3,
    confidence: 0.92,
    latitude: 23.8050,
    longitude: 90.4080,
    timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    isSynced: false,
  ),
];
