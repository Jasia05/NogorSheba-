import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/features/gis/models/gis_analysis.dart';
import 'package:flutter_application_1/features/gis/services/dbscan_service.dart';
import 'package:flutter_application_1/features/gis/services/density_grid.dart';
import 'package:flutter_application_1/features/gis/services/risk_scoring_service.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_test/flutter_test.dart';

final date = DateTime.utc(2026);
Observation item(int index, double north,
        {int severity = 5,
        HazardType type = HazardType.roadCrack,
        double east = 0}) =>
    (
      site: (
        id: 'id$index',
        lat: 24.37 + north / 111195,
        lng: 88.6 + east / 101325
      ),
      type: type,
      severity: severity,
      confirmations: 1,
      witnesses: 0,
      seen: date
    );
AnalysisInput request(List<Observation> items,
        [GisFilter filter = const GisFilter()]) =>
    (items: items, filter: filter, settings: const GisSettings(), now: date);

void main() {
  test('kernel spreads, adds, saturates and includes offscreen contributions',
      () {
    final grid = DensityGrid(120, 120);
    final i = 10 * grid.cols + 10;
    expect(grid.values.every((e) => e == 0), isTrue);
    grid.add(-6, 0, 24);
    expect(grid.values[0], greaterThan(0));
    grid.add(60, 60, 24);
    expect(grid.values[i], 1);
    expect(grid.values[i + 1], closeTo(0.87890625, 1e-6));
    expect(grid.values[i + 4], 0);
    for (var n = 0; n < 10; n++) {
      grid.add(60, 60, 24);
    }
    expect(grid.values[i], DensityGrid.saturation);
    grid.add(double.nan, 60, 24);
    expect(grid.values.every((e) => e.isFinite), isTrue);
  });
  test('zoom and latitude vary radius within display bounds', () {
    expect(DensityGrid.radius(24, 3), 24);
    expect(DensityGrid.radius(24, 17), greaterThan(DensityGrid.radius(24, 16)));
    expect(DensityGrid.radius(60, 16), greaterThan(DensityGrid.radius(24, 16)));
    expect(DensityGrid.radius(90, 20), 88);
    expect(DensityGrid(4096, 4096).values.length, lessThan(65536));
  });
  test(
      'type and severity before clustering, risk after scoring, defaults restore',
      () {
    final points = [
      item(1, 0),
      item(2, 1),
      item(3, 2, type: HazardType.openManhole, severity: 1),
      item(4, 500, severity: 0)
    ];
    AnalysisResult run(GisFilter f) => analyzeHazards(request(points, f));
    expect(run(const GisFilter()).zones.single.members, hasLength(3));
    expect(run(const GisFilter(types: {HazardType.roadCrack})).zones, isEmpty);
    expect(run(const GisFilter(ratings: {5, 0})).singles, hasLength(3));
    expect(run(const GisFilter(ratings: {0})).singles.single.risk.level,
        RiskLevel.insufficient);
    expect(
        run(const GisFilter(levels: {RiskLevel.high})).visible, hasLength(3));
    expect(run(const GisFilter(levels: {RiskLevel.insufficient})).visible,
        hasLength(1));
    expect(run(const GisFilter(showSingles: false)).visible, hasLength(3));
    expect(run(const GisFilter(ratings: {2})).visible, isEmpty);
    expect(run(const GisFilter()).visible, hasLength(4));
  });
  test('ranking sorts by severity-derived score then count and stable number',
      () {
    final items = [
      for (var g = 0; g < 4; g++)
        for (var j = 0; j < 3; j++)
          item(g * 3 + j, g * 500.0, severity: g == 0 ? 4 : 5)
    ];
    final a = analyzeHazards(request(items));
    final b = analyzeHazards(request(items.reversed.toList()));
    expect(a.ranked.map((z) => z.risk.score), [83, 83, 83, 68]);
    expect(
        a.ranked.map((z) => z.area.number), b.ranked.map((z) => z.area.number));
    expect(
        a.ranked.take(3).map((z) => z.area.number), orderedEquals([2, 3, 4]));
  });
  test('100, 500, 1000 synthetic observations with fixed seed', () {
    for (final n in [100, 500, 1000]) {
      final rng = Random(7);
      final req = request([
        for (var i = 0; i < n; i++)
          item(i, rng.nextDouble() * 1000,
              east: rng.nextDouble() * 1000, severity: i % 6)
      ]);
      analyzeHazards(req);
      final times = <int>[];
      for (int k = 0; k < 5; k++) {
        final watch = Stopwatch()..start();
        final r = analyzeHazards(req);
        final count = r.visible.length;
        watch.stop();
        times.add(watch.elapsedMicroseconds);
        expect(count, n);
        expect(r.visible.map((p) => p.item.site.id).toSet(), hasLength(n));
      }
      times.sort();
      debugPrint('GIS_BENCH n=$n microseconds=$times');
    }
  });
  test('1000 colocated points computed in isolate', () async {
    final r = await compute(
        analyzeHazards, request(List.generate(1000, (i) => item(i, 0))));
    expect(r.zones.single.area.coreIds, hasLength(1000));
    expect(r.zones.single.risk.score, 95);
  });
}
