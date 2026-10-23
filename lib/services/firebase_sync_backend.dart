import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import 'photo_hash.dart';
import 'photo_storage.dart';
import 'sync_service.dart';
import '../l10n/l10n.dart';

/// Firestore-এ সব কিছু (Spark প্ল্যান — Firebase Storage নেই):
/// - `reports/{id}` রিপোর্ট; `reports/{id}/witnesses/{uid}` "আমিও দেখেছি"
/// - `photos/{photoId}` ছবি (JPEG blob, ≤ kPhotoBlobMaxBytes); রিপোর্টে `photoUrl` = "fsphoto:{photoId}"
/// - `userStats/{uid}` ২৪ ঘণ্টায় কয়টি রিপোর্ট (দৈনিক সীমা, rules-এ বাধ্য)
/// নিয়ম: firestore.rules দেখুন।
class FirebaseSyncBackend implements SyncBackend {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  FirebaseSyncBackend({
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  })  : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  @override
  String? get currentUid => _auth.currentUser?.uid;

  @override
  Future<void> createReport(HazardReport r) async {
    final uid = currentUid!;
    final ref = _reports.doc(r.id);
    final statsRef = _db.doc('userStats/$uid');

    // প্রতিটি নতুন রিপোর্টের সাথে একই লেখায় userStats-এর গণনা বাড়ে; rules দেখে যে
    // গণনাটা এই রিপোর্টের নামেই বেড়েছে এবং ২৪ ঘণ্টায় kMaxReportsPerDay পেরোয়নি।
    // ২৪ ঘণ্টা পেরিয়েছে কি না সার্ভারের ঘড়িতে ঠিক হয়; ফোনের ঘড়ি ভুল হলে প্রথম
    // অনুমান rules আটকাবে, তখন অন্যটি চেষ্টা।
    Future<void> attempt({required bool? resetWindow}) =>
        _db.runTransaction((tx) async {
          // আগের চেষ্টায় তৈরি হয়ে গিয়ে থাকলে (ack হারিয়ে গেলে) আবার লিখব না,
          // নইলে অন্যদের confirmation মুছে যেত।
          final snap = await tx.get(ref);
          if (snap.exists) return;
          final stats = (await tx.get(statsRef)).data();
          final start = (stats?['windowStart'] as Timestamp?)?.toDate();
          final reset = stats == null ||
              (resetWindow ??
                  (start == null ||
                      DateTime.now().difference(start) >
                          const Duration(hours: 24)));
          if (reset) {
            tx.set(statsRef, {
              'windowStart': FieldValue.serverTimestamp(),
              'count': 1,
              'lastReportId': r.id,
            });
          } else {
            tx.update(statsRef, {
              'count': ((stats['count'] as num?) ?? 0).toInt() + 1,
              'lastReportId': r.id,
            });
          }
          tx.set(ref, toFirestore(r));
        });

    try {
      await attempt(resetWindow: null);
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
      // ঘড়ির অনুমান ভুল হতে পারে — উল্টোটা একবার
      try {
        final stats = (await statsRef.get()).data();
        final start = (stats?['windowStart'] as Timestamp?)?.toDate();
        final guessedReset = stats == null ||
            start == null ||
            DateTime.now().difference(start) > const Duration(hours: 24);
        await attempt(resetWindow: !guessedReset);
      } on FirebaseException catch (e2) {
        if (e2.code != 'permission-denied') rethrow;
        throw StateError(tr.syncDailyLimit(num0(kMaxReportsPerDay)));
      }
    }
  }

  @override
  Future<void> addWitness(HazardReport r, WitnessRecord w) async {
    final batch = _db.batch()
      ..set(_reports.doc(r.id).collection('witnesses').doc(w.uid), {
        'uid': w.uid,
        'at': FieldValue.serverTimestamp(),
        'deviceAt': _utc(w.at),
        'latitude': w.latitude,
        'longitude': w.longitude,
        'accuracy': w.accuracy,
      })
      ..update(_reports.doc(r.id), {
        'witnessUids': FieldValue.arrayUnion([w.uid]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    await batch.commit();
  }

  @override
  Future<List<({String id, String hash})>> findPhotosByHash(String hash) async {
    final snap = await _reports
        .where('photoHashBands', arrayContainsAny: hashBands(hash))
        .limit(20)
        .get(const GetOptions(source: Source.server));
    return [
      for (final d in snap.docs)
        if (d.data()['photoHash'] case final String h) (id: d.id, hash: h),
    ];
  }

  @override
  Future<void> addConfirmations(HazardReport r, int count) async {
    final ref = _reports.doc(r.id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) throw StateError('Report ${r.id} not found on server');
      final oldSeverity = (data['severity'] as num).toInt();
      final oldLastSeen = data['lastSeen'] as String?;
      final lastSeen = r.lastSeen.toUtc().toIso8601String();
      tx.update(ref, {
        'confirmationCount': FieldValue.increment(count),
        'severity': r.severity > oldSeverity ? r.severity : oldSeverity,
        'lastSeen': oldLastSeen == null || lastSeen.compareTo(oldLastSeen) > 0
            ? lastSeen
            : oldLastSeen,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> setAddress(HazardReport r) => _reports.doc(r.id).update({
        'address': r.address,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> pushStatus(HazardReport r) async {
    final ref = _reports.doc(r.id);
    // নতুন করে Repaired হলে সার্ভারের সময় রাখা (নাগরিকের ৭ দিনের হিসাব rules-এ)
    await _db.runTransaction((tx) async {
      final current = (await tx.get(ref)).data();
      final newlyRepaired = r.status == ComplaintStatus.repaired &&
          current?['status'] != ComplaintStatus.repaired.name;
      tx.update(ref, {
        'status': r.status.name,
        // officer-এর টাইপ/severity সংশোধন (না বদলালে একই মান, rules-এ পরিবর্তন গণ্য হয় না)
        'type': r.type.name,
        'severity': r.severity,
        if (r.correctedAt != null) ...{
          'correctedType': r.correctedType?.name,
          'correctedSeverity': r.correctedSeverity,
          'correctedBy': r.correctedBy,
          'correctedAt': _utc(r.correctedAt),
        },
        'estimatedCompletion': _utc(r.estimatedCompletion),
        'contractorNote': r.contractorNote,
        'resolvedAt': _utc(r.resolvedAt),
        // নতুন ছবি বাছাই হলে null (আপলোডের পর setPhotoUrls দেয়)
        'afterRepairPhotoUrl': r.afterRepairPhotoUrl,
        'history': _history(r),
        'acceptedAt': _utc(r.acceptedAt),
        if (newlyRepaired) ...{
          'repairedServerAt': FieldValue.serverTimestamp(),
          'repairLatitude': r.repairLatitude,
          'repairLongitude': r.repairLongitude,
          'repairAccuracy': r.repairAccuracy,
          'repairPhotoAt': _utc(r.repairPhotoAt),
          'fixVerdict': null,
          'fixVerdictAt': null,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> pushVerdict(HazardReport r) => _reports.doc(r.id).update({
        'fixVerdict': r.fixVerdict,
        'fixVerdictAt': _utc(r.fixVerdictAt),
        'history': _history(r),
        if (r.fixVerdict == 'reopened') ...{
          'status': ComplaintStatus.inProgress.name,
          'resolvedAt': null,
          'reopenCount': r.reopenCount,
          'reopenedAt': _utc(r.reopenedAt),
          'reopenComment': r.reopenComment,
          // নতুন আপত্তির ছবি পরে setPhotoUrls দেয়
          'reopenPhotoUrl': null,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      });

  static List<Map<String, dynamic>> _history(HazardReport r) =>
      [for (final e in r.history) e.toJson()];

  @override
  Future<String> uploadPhoto(String localPath,
      {required String photoId,
      required String reportId,
      required String kind}) async {
    final ref = _db.doc('photos/$photoId');
    // আগের চেষ্টায় লেখা হয়ে গিয়ে থাকলে আবার নয় (rules-এ update নিষেধ)
    final existing = await ref.get(const GetOptions(source: Source.server));
    if (!existing.exists) {
      final jpeg =
          await shrinkPhotoForUpload(await File(localPath).readAsBytes());
      await ref.set({
        'jpeg': Blob(jpeg),
        'uid': currentUid,
        'reportId': reportId,
        'kind': kind,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return '$kFirestorePhotoScheme$photoId';
  }

  @override
  Future<void> deletePhoto(String url) async {
    if (!url.startsWith(kFirestorePhotoScheme)) return;
    await _db
        .doc('photos/${url.substring(kFirestorePhotoScheme.length)}')
        .delete();
  }

  @override
  Future<Uint8List?> downloadPhoto(String url) async {
    if (!url.startsWith(kFirestorePhotoScheme)) return null;
    final snap = await _db
        .doc('photos/${url.substring(kFirestorePhotoScheme.length)}')
        .get();
    final blob = snap.data()?['jpeg'];
    return blob is Blob ? blob.bytes : null;
  }

  @override
  Future<void> setPhotoUrls(HazardReport r,
          {String? photoUrl,
          String? afterRepairPhotoUrl,
          String? reopenPhotoUrl}) =>
      _reports.doc(r.id).update({
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (afterRepairPhotoUrl != null)
          'afterRepairPhotoUrl': afterRepairPhotoUrl,
        if (reopenPhotoUrl != null) 'reopenPhotoUrl': reopenPhotoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Stream<void> watchMyReports(String uid) =>
      _reports.where('reporterUid', isEqualTo: uid).snapshots().map((_) {});

  @override
  Future<({List<HazardReport> reports, int? newestMicros})> pullSince(
      int? sinceMicros) async {
    Query<Map<String, dynamic>> query = _reports.orderBy('updatedAt');
    if (sinceMicros != null) {
      query = query.where('updatedAt',
          isGreaterThan: Timestamp.fromMicrosecondsSinceEpoch(sinceMicros));
    }
    final snap = await query
        .limit(kSyncPullPageSize)
        .get(const GetOptions(source: Source.server));

    int? newest;
    final reports = <HazardReport>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      final updatedAt = data['updatedAt'];
      if (updatedAt is Timestamp) {
        newest = updatedAt.microsecondsSinceEpoch;
      }
      reports.add(fromFirestore(doc.id, data));
    }
    return (reports: reports, newestMicros: newest);
  }

  static String? _utc(DateTime? d) => d?.toUtc().toIso8601String();

  /// লোকাল-শুধু ফিল্ড (ফাইল path, sync অবস্থা) সার্ভারে যায় না।
  static Map<String, dynamic> toFirestore(HazardReport r) => {
        'type': r.type.name,
        'severity': r.severity,
        'confidence': r.confidence,
        'latitude': r.latitude,
        'longitude': r.longitude,
        'timestamp': _utc(r.timestamp),
        'authority': r.authority.name,
        'ward': r.ward,
        'streetName': r.streetName,
        'reporterUid': r.reporterId,
        'description': r.description,
        'status': r.status.name,
        'estimatedCompletion': _utc(r.estimatedCompletion),
        'contractorNote': r.contractorNote,
        'resolvedAt': _utc(r.resolvedAt),
        'source': r.source.name,
        'confirmationCount': r.confirmationCount,
        'lastSeen': _utc(r.lastSeen),
        'photoUrl': r.photoUrl,
        'afterRepairPhotoUrl': r.afterRepairPhotoUrl,
        'address': r.address,
        'gpsAccuracy': r.gpsAccuracy,
        'locationSource': r.locationSource,
        'capturedAt': _utc(r.capturedAt),
        'photoHash': r.photoHash,
        if (r.photoHash != null) 'photoHashBands': hashBands(r.photoHash!),
        'photoCheck': r.photoCheck,
        'duplicatePhotoOf': r.duplicatePhotoOf,
        'witnessUids': const <String>[],
        'facesBlurred': r.facesBlurred,
        'areasBlurred': r.areasBlurred,
        'aiTrainingConsent': r.aiTrainingConsent,
        'history': _history(r),
        'reopenCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'aiClass': r.aiClass,
        'aiConfidence': r.aiConfidence,
        'aiSeverity': r.aiSeverity,
        'allDetections': [for (final d in r.allDetections) d.toJson()],
        'modelVersion': r.modelVersion,
        'correctedType': r.correctedType?.name,
        'correctedSeverity': r.correctedSeverity,
        'correctedBy': r.correctedBy,
        'correctedAt': _utc(r.correctedAt),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  static HazardReport fromFirestore(String id, Map<String, dynamic> d) {
    DateTime? local(Object? v) =>
        v is String ? DateTime.parse(v).toLocal() : null;
    return HazardReport.fromJson({
      ...d,
      'id': id,
      'reporterId': d['reporterUid'],
      'timestamp': local(d['timestamp'])?.toIso8601String(),
      'estimatedCompletion': local(d['estimatedCompletion'])?.toIso8601String(),
      'resolvedAt': local(d['resolvedAt'])?.toIso8601String(),
      'lastSeen': local(d['lastSeen'])?.toIso8601String(),
      'correctedAt': local(d['correctedAt'])?.toIso8601String(),
      'capturedAt': local(d['capturedAt'])?.toIso8601String(),
      'createdAt': null,
      'photoHashBands': null,
      'pendingWitness': null,
      'acceptedAt': local(d['acceptedAt'])?.toIso8601String(),
      'repairPhotoAt': local(d['repairPhotoAt'])?.toIso8601String(),
      'fixVerdictAt': local(d['fixVerdictAt'])?.toIso8601String(),
      'reopenedAt': local(d['reopenedAt'])?.toIso8601String(),
      'repairedServerAt': null,
      'reopenPhotoPath': null,
      'photoOriginalPath': null,
      'previousPhotoUrl': null,
      'verdictDirty': false,
      'updatedAt': null,
      'photoPath': null,
      'afterRepairPhotoPath': null,
      'syncStatus': SyncStatus.synced.name,
      'uploaded': true,
      'pendingConfirmations': 0,
      'statusDirty': false,
    });
  }
}
