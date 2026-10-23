import 'package:cloud_firestore/cloud_firestore.dart';

import '../state/user_profile.dart';

/// `users/{uid}`: ব্যবহারকারীর ভাষা ও পরিচিতি শেষ কি না (নিজেরটিই শুধু পড়া/লেখা যায়)।
class FirebaseProfileBackend implements ProfileBackend {
  final FirebaseFirestore _db;
  FirebaseProfileBackend({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  @override
  Future<UserProfile?> fetch(String uid) async {
    final snap = await _db
        .doc('users/$uid')
        .get(const GetOptions(source: Source.server));
    final data = snap.data();
    return data == null ? null : UserProfile.fromJson(data);
  }

  @override
  Future<void> save(String uid, UserProfile p) =>
      _db.doc('users/$uid').set({
        ...p.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
