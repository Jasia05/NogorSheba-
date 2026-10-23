import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/services/detection_display.dart';

void main() {
  DetectionDisplay<String> display() => DetectionDisplay<String>(
        staleAfter: const Duration(seconds: 1),
        alertHold: const Duration(seconds: 3),
      );

  testWidgets('boxes always show only the latest frame', (tester) async {
    final d = display();
    d.showFrame(['pothole']);
    expect(d.boxes, ['pothole']);

    // Pointing away: next frame has no detections → boxes cleared immediately
    d.showFrame([]);
    expect(d.boxes, isEmpty);
    d.dispose();
  });

  testWidgets('boxes clear when no result arrives within the timeout',
      (tester) async {
    final d = display();
    d.showFrame(['pothole']);
    await tester.pump(const Duration(milliseconds: 900));
    expect(d.boxes, ['pothole']);
    await tester.pump(const Duration(milliseconds: 200));
    expect(d.boxes, isEmpty);
    d.dispose();
  });

  testWidgets('a new result restarts the stale timeout', (tester) async {
    final d = display();
    d.showFrame(['a']);
    await tester.pump(const Duration(milliseconds: 800));
    d.showFrame(['b']);
    await tester.pump(const Duration(milliseconds: 800));
    expect(d.boxes, ['b']);
    await tester.pump(const Duration(milliseconds: 300));
    expect(d.boxes, isEmpty);
    d.dispose();
  });

  testWidgets('alert card hides a few seconds after the hazard is gone',
      (tester) async {
    final d = display();
    d.showFrame(['manhole'], confirmedAlert: 'manhole');
    expect(d.alert, 'manhole');

    // Hazard gone: boxes clear at once, card stays for the hold time
    d.showFrame([]);
    expect(d.boxes, isEmpty);
    await tester.pump(const Duration(milliseconds: 2900));
    expect(d.alert, 'manhole');
    await tester.pump(const Duration(milliseconds: 200));
    expect(d.alert, isNull);
    d.dispose();
  });

  testWidgets('a still-confirmed hazard keeps the card up', (tester) async {
    final d = display();
    for (var i = 0; i < 5; i++) {
      d.showFrame(['manhole'], confirmedAlert: 'manhole');
      await tester.pump(const Duration(seconds: 1));
    }
    expect(d.alert, 'manhole');
    d.dispose();
  });
}
