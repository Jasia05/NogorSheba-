import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

import 'package:flutter_application_1/config/app_constants.dart';
import 'package:flutter_application_1/screens/about_ai_screen.dart';
import 'package:flutter_application_1/services/model_info.dart';
import 'package:flutter_application_1/services/tflite_service.dart';
import 'package:flutter_application_1/widgets/ai_info.dart';

void main() {
  test('inference stats: average, p95, min, max over a window', () {
    final s = InferenceStats(window: 5);
    for (final ms in <double>[10, 20, 30, 40, 50, 60]) {
      s.record(ms);
    }
    expect(s.count, 5); // 10 বাদ গেছে
    expect(s.total, 6);
    expect(s.average, 40);
    expect(s.min, 20);
    expect(s.max, 60);
    expect(s.percentile(95), 60);
    expect(InferenceStats().average, isNull);
  });

  test('bundled metrics file is a valid placeholder until replaced', () {
    final m = ModelMetrics.fromJson(
        jsonDecode(File('assets/models/model_metrics.json').readAsStringSync())
            as Map<String, dynamic>);
    expect(m.placeholder, isTrue);
    expect(m.classes.keys,
        ['Severe_Pothole', 'Waterlogged_Road', 'Road_Crack', 'Open_Manhole']);
  });

  test('tools/metrics_to_json.py output is readable by the app', () async {
    final dir = Directory.systemTemp.createTempSync('metrics');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/metrics.txt').writeAsStringSync('''
class                   P      R   mAP50  mAP50-95
Severe_Pothole      0.712  0.654   0.689     0.412
Waterlogged_Road    0.601  0.512   0.555     0.301
Road_Crack           — no validation boxes —
Open_Manhole        0.820  0.700   0.760     0.500
all                 0.711  0.622   0.668     0.404
Background val images with any detection (conf 0.25): 3 / 120  OK
''');
    final run = await Process.run('python3', [
      '-I',
      'tools/metrics_to_json.py',
      '${dir.path}/metrics.txt',
      '-o',
      '${dir.path}/out.json',
      '--model',
      'YOLOv8n float32',
    ]);
    expect(run.exitCode, 0, reason: '${run.stdout}\n${run.stderr}');
    final m = ModelMetrics.fromJson(
        jsonDecode(File('${dir.path}/out.json').readAsStringSync())
            as Map<String, dynamic>);
    expect(m.placeholder, isFalse);
    expect(m.model, 'YOLOv8n float32');
    expect(m.overall!.mAP50, closeTo(0.668, 1e-9));
    expect(m.classes['Severe_Pothole']!.recall, closeTo(0.654, 1e-9));
    expect(m.classes['Road_Crack'], isNull);
    expect(m.notes.single, startsWith('Background'));
  });

  test('model version shown short for the current model', () {
    expect(shortModelVersion(kModelVersion), kModelShortVersion);
    expect(shortModelVersion('old_v1'), 'old_v1');
    expect(shortModelVersion(null), 'unknown model');
  });

  testWidgets('About the AI explains the model, weaknesses and officer check',
      (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(const AboutAiScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('An officer always checks'), findsOneWidget);
    expect(find.text('YOLOv8n object detector'), findsOneWidget);
    expect(find.text(kModelVersion), findsOneWidget);
    expect(
        find.textContaining('Training numbers not added yet'), findsOneWidget);
    expect(find.textContaining('Road cracks are often missed'), findsOneWidget);
    expect(find.textContaining('Measure now ($kQuickBenchmarkRuns runs)'),
        findsOneWidget);
  });
}
