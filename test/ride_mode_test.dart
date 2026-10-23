import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/services/ride_alerts.dart';

// ঢাকায় উত্তরমুখী রাস্তা: অক্ষাংশ ০.০০১ ≈ ১১১ মিটার
const lat0 = 23.7800, lng0 = 90.4000;

HazardReport hazard(String id, double dLat,
        {double dLng = 0,
        ComplaintStatus status = ComplaintStatus.inProgress,
        HazardType type = HazardType.openManhole}) =>
    HazardReport(
      id: id,
      type: type,
      severity: 5,
      confidence: 0.8,
      latitude: lat0 + dLat,
      longitude: lng0 + dLng,
      timestamp: DateTime(2026, 10, 1),
      status: status,
    );

void main() {
  test('bearing and angle helpers', () {
    expect(bearingDegrees(lat0, lng0, lat0 + 0.01, lng0), closeTo(0, 0.5));
    expect(bearingDegrees(lat0, lng0, lat0, lng0 + 0.01), closeTo(90, 0.5));
    expect(bearingDegrees(lat0, lng0, lat0 - 0.01, lng0), closeTo(180, 0.5));
    expect(angleBetween(350, 10), 20);
    expect(angleBetween(90, 270), 180);
  });

  test('warning distance grows with speed, within limits', () {
    expect(warnDistanceFor(0), 100); // হাঁটা/থামা
    expect(warnDistanceFor(60 / 3.6), closeTo(200, 1)); // 60 km/h
    expect(warnDistanceFor(120 / 3.6), 250); // সর্বোচ্চ
  });

  test('warns about an accepted hazard ahead, once per ride', () {
    final engine = RideAlertEngine();
    final hazards = [hazard('AHEAD', 0.0015)]; // ~167 m সামনে
    Iterable<String> step(double dLat, {double speed = 50 / 3.6}) => engine
        .update(
            lat: lat0 + dLat,
            lng: lng0,
            heading: 0,
            speedMps: speed,
            hazards: hazards)
        .alerts
        .map((a) => a.report.id);

    // 50 km/h → সতর্ক দূরত্ব ~167 m: এখনই
    expect(step(0), ['AHEAD']);
    // কাছে এলেও আবার নয়
    expect(step(0.0008), isEmpty);
    expect(engine.warnedCount, 1);
  });

  test('slow speed warns later than fast speed', () {
    final hazards = [hazard('H', 0.0018)]; // ~200 m
    expect(
        RideAlertEngine()
            .update(
                lat: lat0, lng: lng0, heading: 0, speedMps: 3, hazards: hazards)
            .alerts,
        isEmpty);
    expect(
        RideAlertEngine()
            .update(
                lat: lat0,
                lng: lng0,
                heading: 0,
                speedMps: 70 / 3.6,
                hazards: hazards)
            .alerts,
        hasLength(1));
  });

  test('ignores hazards behind, to the side, pending or repaired', () {
    final hazards = [
      hazard('BEHIND', -0.0008),
      hazard('SIDE', 0, dLng: 0.0008), // ৯০° ডানে
      hazard('PENDING', 0.0005, status: ComplaintStatus.pending),
      hazard('REPAIRED', 0.0005, status: ComplaintStatus.repaired),
      hazard('AHEAD', 0.0005),
    ];
    final r = RideAlertEngine().update(
        lat: lat0, lng: lng0, heading: 0, speedMps: 10, hazards: hazards);
    expect(r.alerts.map((a) => a.report.id), ['AHEAD']);
    expect(r.upcoming.map((a) => a.report.id), ['AHEAD']);
  });

  test('without a heading only very close hazards warn', () {
    final engine = RideAlertEngine();
    final far = engine.update(
        lat: lat0,
        lng: lng0,
        heading: null,
        speedMps: 0,
        hazards: [hazard('FAR', 0.0009)]);
    expect(far.alerts, isEmpty);
    expect(far.upcoming, hasLength(1)); // তালিকায় দেখায়
    final near = engine.update(
        lat: lat0,
        lng: lng0,
        heading: null,
        speedMps: 0,
        hazards: [hazard('NEAR', 0.0002)]); // ~22 m
    expect(near.alerts.single.report.id, 'NEAR');
  });

  test('upcoming list: nearest first, at most 5, within 1 km', () {
    final hazards = [
      for (var i = 1; i <= 8; i++) hazard('H$i', 0.001 * i), // 111 m … 888 m
      hazard('TOO_FAR', 0.012),
    ];
    final r = RideAlertEngine().update(
        lat: lat0, lng: lng0, heading: 0, speedMps: 5, hazards: hazards);
    expect(r.upcoming.map((h) => h.report.id), ['H1', 'H2', 'H3', 'H4', 'H5']);
  });

  test('heading from GPS course when fast, from movement when slow', () {
    final t = HeadingTracker();
    expect(t.update(lat: lat0, lng: lng0, gpsCourse: 90, speedMps: 10), 90);
    // ধীরে, GPS course অবিশ্বস্ত: ~৪ মিটার সরলে আগের দিকই থাকে
    expect(t.update(lat: lat0 + 0.00004, lng: lng0, gpsCourse: -1, speedMps: 1),
        90);
    // ~১১ মিটার উত্তরে: দিক এখন উত্তর
    expect(t.update(lat: lat0 + 0.0001, lng: lng0, gpsCourse: -1, speedMps: 1),
        closeTo(0, 1));
  });

  test('spoken warnings in Bangla and English', () {
    expect(rideWarningBangla(HazardType.openManhole, 147),
        'সামনে ১৫০ মিটারে খোলা ম্যানহোল');
    expect(rideWarningEnglish(HazardType.severePothole, 233),
        'Large pothole in 250 metres');
    expect(roundedMeters(4), 10);
    expect(banglaNumber(2026), '২০২৬');
  });

  test('battery drain estimate', () {
    expect(
        batteryDrainPerHour(
            startLevel: 80, nowLevel: 78, elapsed: const Duration(minutes: 3)),
        isNull);
    expect(
        batteryDrainPerHour(
            startLevel: 80, nowLevel: 76, elapsed: const Duration(minutes: 30)),
        closeTo(8, 0.01));
    expect(
        batteryDrainPerHour(
            startLevel: -1, nowLevel: 70, elapsed: const Duration(hours: 1)),
        isNull);
  });
}
