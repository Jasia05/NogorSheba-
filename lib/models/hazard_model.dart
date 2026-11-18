import 'dart:math';

import 'package:flutter/material.dart';

import 'user_role.dart';
import '../config/app_theme.dart';
import '../l10n/l10n.dart';

/// `unknown`: AI কিছু পায়নি, নাগরিক "manual review" পাঠিয়েছেন — officer টাইপ ঠিক করবেন।
/// (নাম দিয়ে সংরক্ষণ হয়, তাই শেষে যোগ করায় পুরোনো ডেটা ঠিক থাকে।)
enum HazardType {
  severePothole,
  openManhole,
  waterloggedRoad,
  roadCrack,
  unknown
}

/// labels.txt-এর প্রতিটি মডেল লেবেল → HazardType (কোনো fallback নেই)।
///
/// labels.txt-এর লাইন ক্রম অবশ্যই ট্রেনিং data.yaml-এর class ক্রমের সাথে মিলতে হবে:
///   0 Severe_Pothole, 1 Waterlogged_Road, 2 Road_Crack (data.yaml-এ Damaged_Road), 3 Open_Manhole
/// ক্রম ভুল হলে প্রতিটি ডিটেকশন ভুল ক্লাসের নাম পাবে।
const Map<String, HazardType> kModelLabelToHazardType = {
  'Severe_Pothole': HazardType.severePothole,
  'Waterlogged_Road': HazardType.waterloggedRoad,
  'Road_Crack': HazardType.roadCrack,
  'Open_Manhole': HazardType.openManhole,
};

/// অজানা লেবেলের জন্য null।
HazardType? hazardTypeFromModelLabel(String label) =>
    kModelLabelToHazardType[label];

extension HazardTypeInfo on HazardType {
  String get label {
    switch (this) {
      case HazardType.severePothole:
        return tr.typeSeverePothole;
      case HazardType.openManhole:
        return tr.typeOpenManhole;
      case HazardType.waterloggedRoad:
        return tr.typeWaterlogging;
      case HazardType.roadCrack:
        return tr.typeRoadCrack;
      case HazardType.unknown:
        return tr.typeUnknown;
    }
  }

  String get emoji => switch (this) {
        HazardType.severePothole => "🕳",
        HazardType.openManhole => "⭕",
        HazardType.waterloggedRoad => "🌊",
        HazardType.roadCrack => "〰️",
        HazardType.unknown => "❓",
      };
}

/// AI-র একটি ডিটেকশন (ছবির 0..1 অনুপাতে বক্স) — রিপোর্টে সব ডিটেকশন রাখা হয় (রিট্রেনিংয়ের জন্য)।
class AiDetection {
  final String label;
  final double score;
  final double x, y, w, h;
  const AiDetection(this.label, this.score, this.x, this.y, this.w, this.h);

  Rect get rect => Rect.fromLTWH(x, y, w, h);

  Map<String, dynamic> toJson() =>
      {'label': label, 'score': score, 'x': x, 'y': y, 'w': w, 'h': h};

  factory AiDetection.fromJson(Map j) => AiDetection(
        j['label'] as String,
        (j['score'] as num).toDouble(),
        (j['x'] as num).toDouble(),
        (j['y'] as num).toDouble(),
        (j['w'] as num).toDouble(),
        (j['h'] as num).toDouble(),
      );
}

enum ComplaintStatus { pending, inProgress, repaired }

/// রিপোর্টের ইতিহাসের একটি ঘটনা (পাবলিক টাইমলাইন ও জবাবদিহির হিসাবের জন্য)।
/// [kind]: submitted, accepted, sentBack, repaired, reopened, fixConfirmed।
class StatusEvent {
  final String kind;
  final DateTime at;
  final String? by;
  const StatusEvent(this.kind, this.at, {this.by});

  static const submitted = 'submitted',
      accepted = 'accepted',
      sentBack = 'sentBack',
      repaired = 'repaired',
      reopened = 'reopened',
      fixConfirmed = 'fixConfirmed';

  Map<String, dynamic> toJson() =>
      {'k': kind, 'at': at.toUtc().toIso8601String(), 'by': by};

  factory StatusEvent.fromJson(Map j) =>
      StatusEvent(j['k'] as String, DateTime.parse(j['at'] as String).toLocal(),
          by: j['by'] as String?);

  /// একই ঘটনা (দুই ডিভাইসের ইতিহাস মেলাতে)।
  String get key => '$kind@${at.toUtc().millisecondsSinceEpoch}';
}

/// দুই ইতিহাস মিলিয়ে সময় অনুযায়ী (ডুপ্লিকেট বাদ)।
List<StatusEvent> mergeHistory(List<StatusEvent> a, List<StatusEvent> b) {
  final byKey = {
    for (final e in [...a, ...b]) e.key: e
  };
  return byKey.values.toList()..sort((x, y) => x.at.compareTo(y.at));
}

/// "আমিও দেখেছি / I see it too" — অন্য একজন ব্যবহারকারী ঘটনাস্থলে গিয়ে নিশ্চিত করেছেন।
class WitnessRecord {
  final String uid;
  final DateTime at;
  final double latitude, longitude;
  final double? accuracy;
  const WitnessRecord({
    required this.uid,
    required this.at,
    required this.latitude,
    required this.longitude,
    this.accuracy,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'at': at.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
      };

  factory WitnessRecord.fromJson(Map j) => WitnessRecord(
        uid: j['uid'] as String,
        at: DateTime.parse(j['at'] as String),
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        accuracy: (j['accuracy'] as num?)?.toDouble(),
      );
}

/// রিপোর্ট কোথা থেকে এসেছে।
enum ReportSource { citizen, dashcam }

/// সার্ভারে পাঠানোর অবস্থা।
enum SyncStatus { pending, synced, failed }

extension ComplaintStatusInfo on ComplaintStatus {
  // Officer-facing label
  String get officerLabel {
    switch (this) {
      case ComplaintStatus.pending:
        return tr.statusPendingOfficer;
      case ComplaintStatus.inProgress:
        return tr.statusInProgressOfficer;
      case ComplaintStatus.repaired:
        return tr.statusRepairedOfficer;
    }
  }

  String get shortLabel {
    switch (this) {
      case ComplaintStatus.pending:
        return tr.statusPendingShort;
      case ComplaintStatus.inProgress:
        return tr.statusInProgressShort;
      case ComplaintStatus.repaired:
        return tr.statusRepairedShort;
    }
  }

  // Citizen-facing label
  String get citizenLabel {
    switch (this) {
      case ComplaintStatus.pending:
        return tr.statusPendingCitizen;
      case ComplaintStatus.inProgress:
        return tr.statusInProgressCitizen;
      case ComplaintStatus.repaired:
        return tr.statusRepairedCitizen;
    }
  }

  /// গাঢ় জমিনের রঙ (সাদা আইকন/লেখার নিচে — ম্যাপ মার্কার), দুই মোডে একই।
  Color get strongColor => switch (this) {
        ComplaintStatus.pending => AppPalette.strongWarning,
        ComplaintStatus.inProgress => AppPalette.strongInfo,
        ComplaintStatus.repaired => AppPalette.strongSuccess,
      };

  /// অবস্থার রঙ (থিম অনুযায়ী): অপেক্ষমাণ = কমলা, গৃহীত/চলমান = নীল, মেরামত = সবুজ।
  Color get color => switch (this) {
        ComplaintStatus.pending => pal.pending,
        ComplaintStatus.inProgress => pal.inProgress,
        ComplaintStatus.repaired => pal.resolved,
      };

  IconData get icon {
    switch (this) {
      case ComplaintStatus.pending:
        return Icons.hourglass_top_rounded;
      case ComplaintStatus.inProgress:
        return Icons.engineering_rounded;
      case ComplaintStatus.repaired:
        return Icons.check_circle_rounded;
    }
  }
}

class HazardReport {
  final String id;
  HazardType type; // officer সংশোধন করতে পারেন
  int severity; // 1 to 5; 0 = unrated (manual review) — merge হলে সর্বোচ্চটি থাকে
  final double confidence; // e.g. 0.94
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  SyncStatus syncStatus;

  // Complaint / jurisdiction info
  final MunicipalityAuthority authority;
  final String ward;
  final String streetName;
  final String? reporterId;
  final String? description;
  String? photoPath;

  // Resolution workflow
  ComplaintStatus status;
  DateTime? estimatedCompletion;
  String? contractorNote;
  String? afterRepairPhotoPath;
  DateTime? resolvedAt;

  // Duplicate merge
  final ReportSource source;

  /// কতগুলো রিপোর্ট (এটি সহ) এই হ্যাজার্ডে merge হয়েছে।
  int confirmationCount;

  /// শেষবার কেউ এই হ্যাজার্ড রিপোর্ট/ডিটেক্ট করেছে।
  DateTime lastSeen;

  // ─────────────── Location details ───────────────

  /// Reverse-geocode করা ঠিকানা (রাস্তা, এলাকা, থানা, শহর); অফলাইনে null, sync-এ পূরণ হয়।
  String? address;

  /// GPS নির্ভুলতা (মিটার), জানা থাকলে।
  final double? gpsAccuracy;

  /// 'device' (তোলার সময় ফোনের GPS), 'dashcam' (ড্যাশক্যাম ডিটেকশনের মুহূর্তের GPS)
  /// বা 'photo_exif' (পুরোনো ভার্সনে গ্যালারির ছবি)।
  final String? locationSource;

  // ─────────────── Anti-fake ───────────────

  /// ছবি তোলার সময় (ফোনের ঘড়ি)। [timestamp] = জমা দেওয়ার সময় (ফোনের ঘড়ি);
  /// সার্ভার নিজের createdAt রাখে, তাই ঘড়ি বদলানো ধরা যায়।
  final DateTime? capturedAt;

  /// ছবির perceptual hash (dHash, 16 hex) — একই ছবি দিয়ে আবার রিপোর্ট ধরতে।
  final String? photoHash;

  /// জমার সময় duplicate-ছবি যাচাই কোথায় হয়েছে: 'online' (সার্ভারসহ) বা 'local'।
  String? photoCheck;

  /// sync-এর সময় সার্ভারে একই/প্রায় একই ছবির অন্য রিপোর্ট পাওয়া গেলে তার id (officer দেখেন)।
  String? duplicatePhotoOf;

  /// যারা "আমিও দেখেছি" চেপেছেন (প্রতি ব্যবহারকারী একবার; সার্ভারের নিয়মে বাধ্য)।
  List<String> witnessUids;

  /// এই ফোনের "আমিও দেখেছি" যা এখনও সার্ভারে যায়নি। শুধু লোকাল।
  WitnessRecord? pendingWitness;

  int get witnessCount => witnessUids.length;

  // ─────────────── Accountability ───────────────

  /// সব status পরিবর্তন সময়সহ (পুরোনো রিপোর্টে খালি — তখন timestamp/resolvedAt থেকে)।
  List<StatusEvent> history;

  /// Officer প্রথম যখন গ্রহণ করেছেন (Pending থেকে সরানো)। গড় মেরামত-সময়ের হিসাবের শুরু।
  DateTime? acceptedAt;

  /// মেরামতের প্রমাণ: ঘটনাস্থলে তোলা ছবির সময় ও GPS (রিপোর্টের ≤৫০ মিটারে)।
  double? repairLatitude, repairLongitude, repairAccuracy;
  DateTime? repairPhotoAt;

  /// রিপোর্টকারীর উত্তর "সত্যিই ঠিক হয়েছে?": 'confirmed' বা 'reopened' (এই মেরামতের জন্য)।
  String? fixVerdict;
  DateTime? fixVerdictAt;

  /// কতবার নাগরিক "ঠিক হয়নি" বলে আবার খুলেছেন।
  int reopenCount;
  DateTime? reopenedAt;
  String? reopenComment;
  String? reopenPhotoPath;
  String? reopenPhotoUrl;

  /// রিপোর্টকারীর উত্তর এখনও সার্ভারে যায়নি। শুধু লোকাল।
  bool verdictDirty;

  bool get wasReopened => reopenCount > 0;

  // ─────────────── Privacy ───────────────

  /// ঝাপসা করার আগের মূল ছবি — শুধু এই ফোনে, কখনো আপলোড হয় না; sync হলে মুছে যায়।
  String? photoOriginalPath;

  /// কতগুলো মুখ নিজে থেকে ও কতগুলো জায়গা হাতে (নম্বর প্লেট ইত্যাদি) ঝাপসা করা হয়েছে।
  int facesBlurred;
  int areasBlurred;

  /// রিপোর্টকারী এই ছবি দিয়ে AI উন্নত করতে রাজি কি না (ডিফল্ট না)।
  bool aiTrainingConsent;

  /// ছবি আবার ঝাপসা করা হলে নতুন সংস্করণ (সার্ভারে নতুন photo id)।
  int photoVersion;

  /// নতুন ছবি আপলোডের পর সার্ভার থেকে মুছতে হবে এমন পুরোনো ছবি। শুধু লোকাল।
  String? previousPhotoUrl;
  bool get needsReopenPhotoUpload =>
      reopenPhotoPath != null && reopenPhotoUrl == null;

  // ─────────────── AI result (মডেল যা বলেছিল, অপরিবর্তিত) ───────────────

  final String? aiClass;
  final double? aiConfidence;
  final int? aiSeverity;
  final List<AiDetection> allDetections;
  final String? modelVersion;

  // ─────────────── Officer correction (রিট্রেনিংয়ের জন্য) ───────────────

  HazardType? correctedType;
  int? correctedSeverity;
  String? correctedBy;
  DateTime? correctedAt;

  // ─────────────── Sync bookkeeping ───────────────

  /// সার্ভারে ছবির download URL (অন্য ডিভাইসে ছবি দেখাতে)।
  String? photoUrl;
  String? afterRepairPhotoUrl;

  /// সার্ভারে ডকুমেন্টটি আছে কি না।
  bool uploaded;

  /// শেষ আপলোডের পরে এই ডিভাইসে যোগ হওয়া confirmation (সার্ভারে increment হবে)।
  int pendingConfirmations;

  /// Officer-এর status পরিবর্তন এখনও সার্ভারে যায়নি।
  bool statusDirty;

  /// এই ফোনে যারা একই হ্যাজার্ড আবার রিপোর্ট করেছেন (confirmation হিসেবে
  /// merge হয়েছে) — যাতে তাদের My Reports-এও রিপোর্টটি দেখা যায়। শুধু লোকাল।
  List<String> confirmedBy;

  bool get needsPhotoUpload => photoPath != null && photoUrl == null;
  bool get needsRepairPhotoUpload =>
      afterRepairPhotoPath != null && afterRepairPhotoUrl == null;

  /// কিছু সার্ভারে পাঠানো বাকি আছে কি না।
  bool get hasPendingChanges =>
      !uploaded ||
      pendingConfirmations > 0 ||
      statusDirty ||
      pendingWitness != null ||
      verdictDirty ||
      needsReopenPhotoUpload ||
      needsPhotoUpload ||
      needsRepairPhotoUpload;

  HazardReport({
    required this.id,
    required this.type,
    required this.severity,
    required this.confidence,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.syncStatus = SyncStatus.pending,
    this.authority = MunicipalityAuthority.dncc,
    this.ward = "Unassigned",
    this.streetName = "Unknown Street",
    this.reporterId,
    this.description,
    this.photoPath,
    this.status = ComplaintStatus.pending,
    this.estimatedCompletion,
    this.contractorNote,
    this.afterRepairPhotoPath,
    this.resolvedAt,
    this.source = ReportSource.citizen,
    this.confirmationCount = 1,
    DateTime? lastSeen,
    this.photoUrl,
    this.afterRepairPhotoUrl,
    this.uploaded = false,
    this.pendingConfirmations = 0,
    this.statusDirty = false,
    List<String>? confirmedBy,
    this.address,
    this.gpsAccuracy,
    this.locationSource,
    this.capturedAt,
    this.photoHash,
    this.photoCheck,
    this.duplicatePhotoOf,
    List<String>? witnessUids,
    this.pendingWitness,
    List<StatusEvent>? history,
    this.acceptedAt,
    this.repairLatitude,
    this.repairLongitude,
    this.repairAccuracy,
    this.repairPhotoAt,
    this.fixVerdict,
    this.fixVerdictAt,
    this.reopenCount = 0,
    this.reopenedAt,
    this.reopenComment,
    this.reopenPhotoPath,
    this.reopenPhotoUrl,
    this.verdictDirty = false,
    this.photoOriginalPath,
    this.facesBlurred = 0,
    this.areasBlurred = 0,
    this.aiTrainingConsent = false,
    this.photoVersion = 0,
    this.previousPhotoUrl,
    this.aiClass,
    this.aiConfidence,
    this.aiSeverity,
    this.allDetections = const [],
    this.modelVersion,
    this.correctedType,
    this.correctedSeverity,
    this.correctedBy,
    this.correctedAt,
  })  : lastSeen = lastSeen ?? timestamp,
        confirmedBy = confirmedBy ?? [],
        witnessUids = witnessUids ?? [],
        history = history ?? [];

  static final Random _idRandom = Random.secure();

  /// কখনো পুনরাবৃত্তি না হওয়া ID: পূর্ণ microsecond timestamp + random suffix।
  static String generateId(String prefix) {
    final suffix = _idRandom.nextInt(1 << 32).toRadixString(16).padLeft(8, '0');
    return "$prefix-${DateTime.now().microsecondsSinceEpoch}-$suffix";
  }

  bool get isSynced => syncStatus == SyncStatus.synced;

  // ─────────────── Local storage (JSON) ───────────────
  // enum নাম দিয়ে সংরক্ষণ, তাই enum-এর ক্রম বদলালেও পুরোনো ডেটা ঠিক থাকে।

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'severity': severity,
        'confidence': confidence,
        'latitude': latitude,
        'longitude': longitude,
        'timestamp': timestamp.toIso8601String(),
        'syncStatus': syncStatus.name,
        'authority': authority.name,
        'ward': ward,
        'streetName': streetName,
        'reporterId': reporterId,
        'description': description,
        'photoPath': photoPath,
        'status': status.name,
        'estimatedCompletion': estimatedCompletion?.toIso8601String(),
        'contractorNote': contractorNote,
        'afterRepairPhotoPath': afterRepairPhotoPath,
        'resolvedAt': resolvedAt?.toIso8601String(),
        'source': source.name,
        'confirmationCount': confirmationCount,
        'lastSeen': lastSeen.toIso8601String(),
        'photoUrl': photoUrl,
        'afterRepairPhotoUrl': afterRepairPhotoUrl,
        'uploaded': uploaded,
        'pendingConfirmations': pendingConfirmations,
        'statusDirty': statusDirty,
        'confirmedBy': confirmedBy,
        'address': address,
        'gpsAccuracy': gpsAccuracy,
        'locationSource': locationSource,
        'capturedAt': capturedAt?.toIso8601String(),
        'photoHash': photoHash,
        'photoCheck': photoCheck,
        'duplicatePhotoOf': duplicatePhotoOf,
        'witnessUids': witnessUids,
        'pendingWitness': pendingWitness?.toJson(),
        'history': [for (final e in history) e.toJson()],
        'acceptedAt': acceptedAt?.toIso8601String(),
        'repairLatitude': repairLatitude,
        'repairLongitude': repairLongitude,
        'repairAccuracy': repairAccuracy,
        'repairPhotoAt': repairPhotoAt?.toIso8601String(),
        'fixVerdict': fixVerdict,
        'fixVerdictAt': fixVerdictAt?.toIso8601String(),
        'reopenCount': reopenCount,
        'reopenedAt': reopenedAt?.toIso8601String(),
        'reopenComment': reopenComment,
        'reopenPhotoPath': reopenPhotoPath,
        'reopenPhotoUrl': reopenPhotoUrl,
        'verdictDirty': verdictDirty,
        'photoOriginalPath': photoOriginalPath,
        'facesBlurred': facesBlurred,
        'areasBlurred': areasBlurred,
        'aiTrainingConsent': aiTrainingConsent,
        'photoVersion': photoVersion,
        'previousPhotoUrl': previousPhotoUrl,
        'aiClass': aiClass,
        'aiConfidence': aiConfidence,
        'aiSeverity': aiSeverity,
        'allDetections': [for (final d in allDetections) d.toJson()],
        'modelVersion': modelVersion,
        'correctedType': correctedType?.name,
        'correctedSeverity': correctedSeverity,
        'correctedBy': correctedBy,
        'correctedAt': correctedAt?.toIso8601String(),
      };

  factory HazardReport.fromJson(Map<String, dynamic> j) {
    T byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    DateTime? date(Object? v) => v == null ? null : DateTime.parse(v as String);

    return HazardReport(
      id: j['id'] as String,
      type: byName(HazardType.values, j['type'], HazardType.severePothole),
      severity: (j['severity'] as num).toInt(),
      confidence: (j['confidence'] as num).toDouble(),
      latitude: (j['latitude'] as num).toDouble(),
      longitude: (j['longitude'] as num).toDouble(),
      timestamp: date(j['timestamp'])!,
      syncStatus:
          byName(SyncStatus.values, j['syncStatus'], SyncStatus.pending),
      authority: byName(MunicipalityAuthority.values, j['authority'],
          MunicipalityAuthority.dncc),
      ward: j['ward'] as String? ?? "Unassigned",
      streetName: j['streetName'] as String? ?? "Unknown Street",
      reporterId: j['reporterId'] as String?,
      description: j['description'] as String?,
      photoPath: j['photoPath'] as String?,
      status:
          byName(ComplaintStatus.values, j['status'], ComplaintStatus.pending),
      estimatedCompletion: date(j['estimatedCompletion']),
      contractorNote: j['contractorNote'] as String?,
      afterRepairPhotoPath: j['afterRepairPhotoPath'] as String?,
      resolvedAt: date(j['resolvedAt']),
      source: byName(ReportSource.values, j['source'], ReportSource.citizen),
      confirmationCount: (j['confirmationCount'] as num?)?.toInt() ?? 1,
      lastSeen: date(j['lastSeen']),
      photoUrl: j['photoUrl'] as String?,
      afterRepairPhotoUrl: j['afterRepairPhotoUrl'] as String?,
      uploaded: j['uploaded'] as bool? ?? false,
      pendingConfirmations: (j['pendingConfirmations'] as num?)?.toInt() ?? 0,
      statusDirty: j['statusDirty'] as bool? ?? false,
      confirmedBy: [
        for (final v in j['confirmedBy'] as List? ?? const []) v as String
      ],
      address: j['address'] as String?,
      gpsAccuracy: (j['gpsAccuracy'] as num?)?.toDouble(),
      locationSource: j['locationSource'] as String?,
      capturedAt: date(j['capturedAt']),
      photoHash: j['photoHash'] as String?,
      photoCheck: j['photoCheck'] as String?,
      duplicatePhotoOf: j['duplicatePhotoOf'] as String?,
      witnessUids: [
        for (final v in j['witnessUids'] as List? ?? const []) v as String
      ],
      pendingWitness: j['pendingWitness'] == null
          ? null
          : WitnessRecord.fromJson(j['pendingWitness'] as Map),
      history: [
        for (final e in j['history'] as List? ?? const [])
          StatusEvent.fromJson(e as Map)
      ],
      acceptedAt: date(j['acceptedAt']),
      repairLatitude: (j['repairLatitude'] as num?)?.toDouble(),
      repairLongitude: (j['repairLongitude'] as num?)?.toDouble(),
      repairAccuracy: (j['repairAccuracy'] as num?)?.toDouble(),
      repairPhotoAt: date(j['repairPhotoAt']),
      fixVerdict: j['fixVerdict'] as String?,
      fixVerdictAt: date(j['fixVerdictAt']),
      reopenCount: (j['reopenCount'] as num?)?.toInt() ?? 0,
      reopenedAt: date(j['reopenedAt']),
      reopenComment: j['reopenComment'] as String?,
      reopenPhotoPath: j['reopenPhotoPath'] as String?,
      reopenPhotoUrl: j['reopenPhotoUrl'] as String?,
      verdictDirty: j['verdictDirty'] as bool? ?? false,
      photoOriginalPath: j['photoOriginalPath'] as String?,
      facesBlurred: (j['facesBlurred'] as num?)?.toInt() ?? 0,
      areasBlurred: (j['areasBlurred'] as num?)?.toInt() ?? 0,
      aiTrainingConsent: j['aiTrainingConsent'] as bool? ?? false,
      photoVersion: (j['photoVersion'] as num?)?.toInt() ?? 0,
      previousPhotoUrl: j['previousPhotoUrl'] as String?,
      aiClass: j['aiClass'] as String?,
      aiConfidence: (j['aiConfidence'] as num?)?.toDouble(),
      aiSeverity: (j['aiSeverity'] as num?)?.toInt(),
      allDetections: [
        for (final d in (j['allDetections'] as List?) ?? const [])
          AiDetection.fromJson(d as Map),
      ],
      modelVersion: j['modelVersion'] as String?,
      correctedType: j['correctedType'] == null
          ? null
          : byName(HazardType.values, j['correctedType'], HazardType.unknown),
      correctedSeverity: (j['correctedSeverity'] as num?)?.toInt(),
      correctedBy: j['correctedBy'] as String?,
      correctedAt: date(j['correctedAt']),
    );
  }

  /// Officer AI-র টাইপ/severity বদলেছেন কি না।
  bool get wasCorrectedByOfficer => correctedAt != null;

  bool get isActiveHazard => status != ComplaintStatus.repaired;

  /// ব্যবহারকারী নিজে Submit করেছেন কি না। আগের ভার্সনে ড্যাশক্যাম নিজে থেকে রিপোর্ট
  /// বানাত (source = dashcam) — সেগুলো ম্যাপ, sync ও officer ড্যাশবোর্ডে যায় না।
  bool get isUserSubmitted => source != ReportSource.dashcam;

  /// ড্রাইভারের ম্যাপে দেখাবে কি না: ব্যবহারকারী জমা দিয়েছেন, officer গ্রহণ করেছেন
  /// (Pending নয়), এবং এখনও মেরামত হয়নি।
  bool get isOnMap =>
      isUserSubmitted && isActiveHazard && status != ComplaintStatus.pending;

  String get typeName => type.label;

  /// দেখানোর জন্য জায়গার নাম: ঠিকানা, নইলে রাস্তার নাম, নইলে স্থানাঙ্ক।
  String get placeLabel =>
      address ??
      (streetName == "Unknown Street"
          ? "${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}"
          : streetName);

  IconData get typeIcon {
    switch (type) {
      case HazardType.severePothole:
        return Icons.warning_rounded;
      case HazardType.openManhole:
        return Icons.radio_button_unchecked;
      case HazardType.waterloggedRoad:
        return Icons.water_drop_rounded;
      case HazardType.roadCrack:
        return Icons.texture_rounded;
      case HazardType.unknown:
        return Icons.help_outline_rounded;
    }
  }
}
