import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' show AppleSettings;
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'package:flutter_application_1/screens/home_screen.dart';
import 'package:flutter_application_1/screens/ride_mode_screen.dart';
import 'package:flutter_application_1/state/hazard_store.dart';

import 'test_app.dart';

/// ফোনের GPS-এর নকল: অনুমতি, লোকেশন সার্ভিস ও অবস্থানের ধারা নিয়ন্ত্রণ করা যায়।
class FakeGps extends GeolocatorPlatform with MockPlatformInterfaceMixin {
  bool serviceOn = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission afterRequest = LocationPermission.whileInUse;
  final positions = StreamController<Position>.broadcast(sync: true);
  LocationSettings? lastSettings;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceOn;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async =>
      permission = afterRequest;
  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) {
    lastSettings = locationSettings;
    return positions.stream;
  }

  @override
  Future<bool> openAppSettings() async => true;
  @override
  Future<bool> openLocationSettings() async => true;
}

Position at(double lat, double lng,
        {double speed = 11, double heading = 0, double accuracy = 5}) =>
    Position(
      latitude: lat,
      longitude: lng,
      timestamp: DateTime.now(),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: heading,
      headingAccuracy: 5,
      speed: speed,
      speedAccuracy: 1,
    );

late FakeGps gps;

Future<void> openRide(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(testApp(const RideModeScreen()));
  await tester.pump();
  await tester.pump();
}

void main() {
  setUp(() {
    gps = FakeGps();
    GeolocatorPlatform.instance = gps;
    hazardStore.removeReports([for (final r in hazardStore.all) r.id]);
  });

  testWidgets('Home toggle opens Ride mode', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        testApp(HomeScreen(onStartDashcam: () {}, onReportHazard: () {})));
    await tester.pump();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RideModeScreen), findsOneWidget);
  });

  testWidgets('location services off → clear message + Open Settings',
      (tester) async {
    gps.serviceOn = false;
    await openRide(tester);
    expect(find.textContaining('Location Services are off'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
  });

  testWidgets('permission refused → asks, then explains', (tester) async {
    gps
      ..permission = LocationPermission.denied
      ..afterRequest = LocationPermission.denied;
    await openRide(tester);
    expect(find.textContaining('needs your location'), findsOneWidget);
    expect(find.text('Allow location'), findsOneWidget);
    // "Allow location" আবার চেষ্টা করে — এবার অনুমতি দিলে GPS-এর অপেক্ষা
    gps.afterRequest = LocationPermission.whileInUse;
    await tester.tap(find.text('Allow location'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting for GPS…'), findsWidgets);
  });

  testWidgets('permission denied forever → Settings instructions',
      (tester) async {
    gps.permission = LocationPermission.deniedForever;
    await openRide(tester);
    expect(find.textContaining('While Using the App'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);
  });

  testWidgets('turns on with no hazards: 0 nearby, keeps watching',
      (tester) async {
    await openRide(tester);
    expect(find.text('Waiting for GPS…'), findsWidgets);
    gps.positions.add(at(23.78, 90.41));
    await tester.pump();
    expect(find.text('Ride mode is on'), findsOneWidget);
    expect(find.text('0 hazards nearby'), findsOneWidget);
    expect(find.textContaining('No accepted hazards in the cache yet'),
        findsOneWidget);
  });

  testWidgets('iPhone: foreground-only location (no background updates)',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await openRide(tester);
      final s = gps.lastSettings;
      expect(s, isA<AppleSettings>());
      expect((s as AppleSettings).allowBackgroundLocationUpdates, isFalse);
      expect(s.showBackgroundLocationIndicator, isFalse);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('weak GPS is reported', (tester) async {
    await openRide(tester);
    gps.positions.add(at(23.78, 90.41, accuracy: 120));
    await tester.pump();
    expect(find.textContaining('GPS is weak (±120 m)'), findsOneWidget);
  });

  testWidgets('debug: test hazard 150 m ahead → listed, then warns on approach',
      (tester) async {
    await openRide(tester);
    // উত্তরমুখী ৪০ কিমি/ঘণ্টা
    gps.positions.add(at(23.7800, 90.4100, heading: 0));
    await tester.pump();
    await tester.tap(find.text('Create a test hazard 150 m ahead'));
    await tester.pump();
    expect(find.text('1 hazard nearby'), findsOneWidget);
    expect(find.textContaining('cached accepted hazards: 1'), findsOneWidget);

    // ১০০ মিটার সামনে এগোলে (বাকি ~৫০ মিটার) সতর্কতা
    gps.positions.add(at(23.7809, 90.4100, heading: 0));
    await tester.pump();
    expect(find.textContaining('Open manhole in'), findsWidgets);

    await tester.tap(find.text('Remove test hazards'));
    await tester.pump();
    expect(hazardStore.activeHazards, isEmpty);
  });
}
