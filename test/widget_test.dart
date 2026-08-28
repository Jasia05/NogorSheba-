// Basic Flutter widget test for RoadHazardApp.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('RoadHazardApp builds without crashing', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const RoadHazardApp());
    await tester.pump();

    // Verify the app's MaterialApp is present and titled correctly.
    final materialAppFinder = find.byType(MaterialApp);
    expect(materialAppFinder, findsOneWidget);

    final MaterialApp app = tester.widget(materialAppFinder);
    expect(app.title, 'Road Hazard Edge-AI');
  });
}
