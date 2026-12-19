import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/state/submission_log.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ignores malformed dates and keeps users’ logs separate', () async {
    final aliceAt = DateTime.utc(2026, 12, 19, 10);
    final bobAt = DateTime.utc(2026, 12, 19, 11);

    SharedPreferences.setMockInitialValues({
      'report_submissions_alice': [
        'not-a-date',
        aliceAt.toIso8601String(),
      ],
      'report_submissions_bob': [bobAt.toIso8601String()],
    });

    expect(await SubmissionLog.load('alice'), [aliceAt]);
    expect(await SubmissionLog.load('bob'), [bobAt]);
  });

  test('removes entries older than 24 hours when recording', () async {
    final now = DateTime.utc(2026, 12, 19, 12);

    await SubmissionLog.record(
        'alice', now.subtract(const Duration(hours: 26)));
    await SubmissionLog.record('alice', now);

    expect(await SubmissionLog.load('alice'), [now]);
  });
}
