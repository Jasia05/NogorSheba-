import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import 'account_deletion.dart';

/// অ্যাকাউন্ট মোছার Firebase অংশ। অনুমতি: firestore.rules দেখুন।
class FirebasePrivacyBackend implements PrivacyBackend {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  FirebasePrivacyBackend({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  @override
  Future<void> reauthenticate(String password) async {
    final user = _auth.currentUser;
    if (user == null || user.email == null) {
      throw StateError('Not signed in');
    }
    await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password));
  }

  @override
  Future<void> deleteReport(HazardReport r) async {
    final batch = _db.batch()..delete(_db.doc('reports/${r.id}'));
    final url = r.photoUrl;
    if (url != null && url.startsWith(kFirestorePhotoScheme)) {
      batch.delete(
          _db.doc('photos/${url.substring(kFirestorePhotoScheme.length)}'));
    }
    await batch.commit();
  }

  @override
  Future<void> anonymizeReport(HazardReport r) =>
      _db.doc('reports/${r.id}').update({
        'reporterUid': 'deleted',
        'description': null,
        'reopenComment': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> removeWitness(HazardReport r, String uid) async {
    final batch = _db.batch()
      ..delete(_db.doc('reports/${r.id}/witnesses/$uid'))
      ..update(_db.doc('reports/${r.id}'), {
        'witnessUids': FieldValue.arrayRemove([uid]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    await batch.commit();
  }

  /// দৈনিক সীমার গণনা ও প্রোফাইল (ভাষা, নির্দেশনা) — দুটোই মুছে ফেলা।
  @override
  Future<void> deleteUserStats(String uid) => (_db.batch()
        ..delete(_db.doc('userStats/$uid'))
        ..delete(_db.doc('users/$uid')))
      .commit();

  @override
  Future<void> deleteAuthUser() => _auth.currentUser!.delete();
}
