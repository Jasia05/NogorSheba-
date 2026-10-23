import 'package:shared_preferences/shared_preferences.dart';

import '../services/report_integrity.dart';

/// প্রতিটি জমা দেওয়ার সময় (ব্যবহারকারী অনুযায়ী) — দৈনিক সীমার জন্য। অফলাইনেও কাজ করে;
/// merge হওয়া রিপোর্টও গোনা হয়। সার্ভারে firestore.rules আলাদাভাবে সীমা বাধ্য করে।
class SubmissionLog {
  static String _key(String uid) => 'report_submissions_$uid';

  static Future<List<DateTime>> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final s in prefs.getStringList(_key(uid)) ?? const <String>[])
        if (DateTime.tryParse(s) case final t?) t,
    ];
  }

  static Future<String?> limitProblem(String uid, {DateTime? now}) async =>
      dailyLimitProblem(await load(uid), now ?? DateTime.now());

  static Future<void> record(String uid, DateTime at) async {
    final prefs = await SharedPreferences.getInstance();
    final recent = (await load(uid))
        .where((t) => at.difference(t) < const Duration(hours: 24))
        .toList()
      ..add(at);
    await prefs.setStringList(
        _key(uid), [for (final t in recent) t.toIso8601String()]);
  }
}
