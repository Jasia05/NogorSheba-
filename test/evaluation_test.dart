import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/screens/eval/sus_survey_screen.dart';
import 'package:flutter_application_1/services/evaluation.dart';
import 'package:flutter_application_1/services/tflite_service.dart';
import 'package:flutter_application_1/state/eval_store.dart';

import 'test_app.dart';

const labels = [
  'Severe_Pothole',
  'Open_Manhole',
  'Waterlogged_Road',
  'Road_Crack'
];

FieldTestRecord record(String id, String truth, List<Recognition> recs,
    {double threshold = 0.4, String lighting = 'day', double ms = 20}) {
  final p = predictFromDetections(recs, threshold);
  return FieldTestRecord(
    id: id,
    at: DateTime(2026, 10, 22, 10),
    groundTruth: truth,
    predicted: p.type,
    confidence: p.confidence,
    detections: [
      for (final r in recs) AiDetection(r.label, r.score, r.x, r.y, r.w, r.h)
    ],
    inferenceMs: ms,
    preprocessMs: 3,
    latitude: 23.79,
    longitude: 90.41,
    gpsAccuracy: 8,
    lighting: lighting,
    brightness: 0.5,
    modelVersion: 'test, "quoted"',
    delegate: 'Metal',
    threshold: threshold,
    rawThreshold: 0.1,
  );
}

/// [isolated]: user site-packages ছাড়া (matplotlib লাগে না এমন হিসাবের জন্য)।
Future<ProcessResult> python(List<String> args, {bool isolated = true}) =>
    Process.run('python3', [if (isolated) '-I', ...args]);

void main() {
  test('CSV cells with commas, quotes and new lines are escaped', () {
    expect(csvCell('a,b'), '"a,b"');
    expect(csvCell('say "hi"'), '"say ""hi"""');
    expect(csvCell('x\ny'), '"x\ny"');
    expect(csvCell(null), '');
    expect(
        toCsv([
          'a',
          'b'
        ], [
          [1, 'x,y']
        ]),
        'a,b\n1,"x,y"');
  });

  test('SUS scoring: known cases', () {
    expect(susScore([5, 1, 5, 1, 5, 1, 5, 1, 5, 1]), 100);
    expect(susScore([1, 5, 1, 5, 1, 5, 1, 5, 1, 5]), 0);
    expect(susScore([3, 3, 3, 3, 3, 3, 3, 3, 3, 3]), 50);
    expect(susScore([4, 2, 4, 2, 4, 2, 4, 2, 4, 2]), 75);
    expect(() => susScore([1, 2, 3]), throwsArgumentError);
    expect(susAdjective(72.5), 'Good');
  });

  test('timing summary', () {
    final t = TimingSummary.of([10, 20, 30, 40, 1000])!;
    expect([t.count, t.average, t.min, t.max, t.p95], [5, 220, 10, 1000, 1000]);
    expect(TimingSummary.of([]), isNull);
    expect(TimingSummary.of([25])!.fps, 40);
  });

  test('lighting guess', () {
    expect(guessLighting(0.5, DateTime(2026, 1, 1, 13)), 'day');
    expect(guessLighting(0.1, DateTime(2026, 1, 1, 13)), 'night');
    expect(guessLighting(0.25, DateTime(2026, 1, 1, 22)), 'night');
  });

  group('app ↔ tools/*.py parity', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('eval'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('field_eval.py decides each photo exactly like the app', () async {
      final rnd = Random(7);
      final records = <FieldTestRecord>[];
      for (var i = 0; i < 300; i++) {
        final recs = [
          for (var k = 0; k < rnd.nextInt(4); k++)
            Recognition(
              label: labels[rnd.nextInt(4)],
              score: (rnd.nextDouble() * 0.9 + 0.05),
              x: rnd.nextDouble() * 0.6,
              y: rnd.nextDouble() * 0.6,
              w: rnd.nextDouble() * 0.4,
              h: rnd.nextDouble() * 0.4,
            )
        ];
        records.add(record('R$i', 'none', recs));
      }
      final csv = File('${tmp.path}/field.csv')
        ..writeAsStringSync(
            toCsv(FieldTestRecord.csvHeader, records.map((r) => r.toCsvRow())));
      for (final th in [0.25, 0.4, 0.6]) {
        final run = await python([
          '-c',
          '''
import sys, json
sys.path.insert(0, "tools")
import field_eval as f
rows = f.load(sys.argv[1])
print(json.dumps(f.predictions(rows, float(sys.argv[2]))))
''',
          csv.path,
          '$th',
        ]);
        expect(run.exitCode, 0, reason: '${run.stderr}');
        final py = (jsonDecode(run.stdout as String) as List).cast<String>();
        final dart = [
          for (final r in records)
            predictFromDetections([
              for (final d in r.detections)
                Recognition(
                    label: d.label,
                    score: d.score,
                    x: d.x,
                    y: d.y,
                    w: d.w,
                    h: d.h)
            ], th)
                .type
        ];
        // CSV-তে ৪ ঘর দশমিক — ঠিক সীমার উপর score হলে পার্থক্য হতে পারে; প্রায় সব মিলতে হবে
        final same = [for (var i = 0; i < py.length; i++) py[i] == dart[i]]
            .where((x) => x)
            .length;
        expect(same, greaterThanOrEqualTo(records.length - 1),
            reason: 'th $th');
      }
    });

    test('field_eval.py report: accuracy, false alarms, lighting, PNG',
        () async {
      Recognition rec(String label, double score) =>
          Recognition(label: label, score: score, x: .3, y: .5, w: .2, h: .2);
      final rows = [
        record('A', 'severePothole', [rec('Severe_Pothole', .8)]),
        record('B', 'severePothole', [rec('Severe_Pothole', .3)]), // missed
        record('C', 'openManhole', [rec('Open_Manhole', .7)],
            lighting: 'night'),
        record('D', 'none', [rec('Waterlogged_Road', .5)]), // false alarm
        record('E', 'none', []),
      ];
      final csv = File('${tmp.path}/f.csv')
        ..writeAsStringSync(
            toCsv(FieldTestRecord.csvHeader, rows.map((r) => r.toCsvRow())));
      final run = await python([
        'tools/field_eval.py',
        csv.path,
        '--sweep',
        '--png',
        '${tmp.path}/cm.png'
      ], isolated: false);
      expect(run.exitCode, 0, reason: '${run.stderr}');
      final out = run.stdout as String;
      expect(out, contains('5 photos'));
      expect(out, contains('Overall accuracy: 60.0%'));
      expect(out, contains('False alarms on hazard-free photos: 1 / 2'));
      expect(out, contains('Hazards missed: 1 / 3'));
      expect(out, contains('night'));
      expect(out, contains('Threshold sweep'));
      expect(File('${tmp.path}/cm.png').existsSync(), isTrue);
    });

    test('sus_summary.py matches the app scores', () async {
      final rnd = Random(3);
      final responses = [
        for (var i = 0; i < 15; i++)
          SusResponse('P$i', DateTime(2026, 10, 22), i.isEven ? 'bn' : 'en',
              [for (var q = 0; q < 10; q++) rnd.nextInt(5) + 1])
      ];
      final csv = File('${tmp.path}/sus.csv')
        ..writeAsStringSync(
            toCsv(SusResponse.csvHeader, responses.map((r) => r.toCsvRow())));
      final run = await python(['tools/sus_summary.py', csv.path]);
      expect(run.exitCode, 0, reason: '${run.stderr}');
      final mean = meanSd([for (final r in responses) r.score]).mean;
      expect(run.stdout as String,
          contains('Mean SUS: ${mean.toStringAsFixed(1)}'));
      for (final r in responses) {
        expect(
            run.stdout as String,
            contains('${r.participant.padRight(6)} ${r.language.padRight(3)} '
                '${r.score.toStringAsFixed(1).padLeft(5)}'));
      }
    });
  });

  test('store keeps records across restarts and numbers participants',
      () async {
    final dir = Directory.systemTemp.createTempSync('evalstore');
    addTearDown(() => dir.deleteSync(recursive: true));
    final a = EvalStore(directory: dir.path);
    await a.load();
    await a.addSus(SusResponse(a.nextParticipant(), DateTime(2026), 'en',
        [4, 2, 4, 2, 4, 2, 4, 2, 4, 2]));
    await a.addFieldTest(record('F1', 'none', const []));
    expect(a.nextParticipant(), 'P02');
    final b = EvalStore(directory: dir.path);
    await b.load();
    expect(b.sus.single.score, 75);
    expect(b.fieldTests.single.id, 'F1');
    expect(b.susCsv().split('\n').first, startsWith('participant,timestamp'));
  });

  testWidgets('SUS form: all 10 needed, shows score, own language switch',
      (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = Directory.systemTemp.createTempSync('sus');
    addTearDown(() => dir.deleteSync(recursive: true));
    evalStore
      ..directory = dir.path
      ..sus.clear();
    await tester.pumpWidget(testApp(const SusSurveyScreen()));
    await tester.pumpAndSettle();
    expect(find.text('I thought the app was easy to use.'), findsOneWidget);

    await tester.tap(find.text('Submit answers'));
    await tester.pump();
    expect(find.textContaining('10 left'), findsOneWidget);

    // সব প্রশ্নে "4 · Agree"
    final agree = find.text('4 · Agree');
    expect(agree, findsNWidgets(10));
    for (var i = 0; i < 10; i++) {
      await tester.tap(agree.at(i));
    }
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('Submit answers'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Score: 50.0'), findsOneWidget);
    expect(evalStore.sus.single.answers, List.filled(10, 4));

    await tester.tap(find.text('Next participant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('বাংলা'));
    await tester.pumpAndSettle();
    expect(find.text('অ্যাপটি ব্যবহার করা সহজ মনে হয়েছে।'), findsOneWidget);
  });
}
