import 'dart:math';

import 'package:flutter_application_1/features/gis/services/dbscan_service.dart';
import 'package:flutter_test/flutter_test.dart';

Site point(int i, num north) =>
    (id: 'p$i', lat: 24.37 + north * 180 / pi / earthMeters, lng: 88.6);

ClusteringResult line(List<num> meters, {double eps = 50, int min = 3}) =>
    const DbscanService().run(
        [for (var i = 0; i < meters.length; i++) point(i, meters[i])],
        GisSettings(meters: eps, points: min));

void main() {
  test('empty', () => expect(line([]).noise, isEmpty));
  test('isolated', () => expect(line([0]).noise.single, point(0, 0)));
  test('two below threshold', () => expect(line([0, 1]).noise, hasLength(2)));
  test('exact threshold counts self',
      () => expect(line([0, 1, 2]).clusters.single.coreIds, hasLength(3)));
  test('within epsilon',
      () => expect(line([0, 49], min: 2).clusters, hasLength(1)));
  test('outside epsilon',
      () => expect(line([0, 50.001], min: 2).noise, hasLength(2)));
  test(
      'inclusive boundary', () => expect(line([0, 50], min: 2).noise, isEmpty));
  test('separated groups',
      () => expect(line([0, 1, 2, 200, 201, 202]).clusters, hasLength(2)));
  test('core and border counts', () {
    final c = line([0, 40, 80]).clusters.single;
    expect(c.coreIds, {'p1'});
    expect(c.borderCount, 2);
    expect(c.radiusMeters, closeTo(40, 1e-5));
    expect(c.center.lat, closeTo(point(0, 40).lat, 1e-8));
  });
  test('noise only outside reach',
      () => expect(line([0, 5, 10, 70]).noise.single.id, 'p3'));
  test('first seed noise becomes border', () {
    final r = line([0, 40, 80]);
    expect(r.noise, isEmpty);
    expect(r.clusters.single.members.first.id, 'p0');
    expect(r.clusters.single.coreIds, isNot(contains('p0')));
  });
  test(
      'density connected chain',
      () => expect(line([0, 40, 80, 120, 160, 200]).clusters.single.members,
          hasLength(6)));
  test('distinct reports identical coordinates',
      () => expect(line([0, 0, 0]).clusters.single.members, hasLength(3)));
  test('invalid, empty IDs and duplicate IDs excluded', () {
    final r = const DbscanService().run([
      point(1, 0),
      point(1, 1),
      point(1, 0),
      point(2, double.nan),
      point(3, double.infinity),
      point(4, 1e8),
      (id: 'q', lat: 20.0, lng: 181.0),
      (id: '', lat: 0.0, lng: 0.0)
    ]);
    expect(r.rejected, 7);
    expect(r.noise.single, point(1, 0));
  });
  test('epsilon increases and decreases', () {
    for (final e in [10.0, 50.0, 200.0, 20.0]) {
      expect(line([0, 40, 80], eps: e).clusters.length, e >= 40 ? 1 : 0);
    }
  });
  test('minimum points changes', () {
    for (final m in [2, 3, 4, 10]) {
      expect(line([1, 2, 3], min: m).clusters.length, m <= 3 ? 1 : 0);
    }
  });
  test('invalid settings rejected even on empty input', () {
    for (final e in [9.0, 201.0, double.nan, double.infinity]) {
      expect(() => line([], eps: e), throwsArgumentError);
    }
    for (final m in [1, 11]) {
      expect(() => line([], min: m), throwsRangeError);
    }
  });
  test('determinism, ambiguous border belongs to first core only', () {
    final input = [0, 1, 2, 40, 85, 130, 168, 169, 170, 500]
        .asMap()
        .entries
        .map((e) => point(e.key, e.value))
        .toList();
    for (var i = 0; i < 8; i++) {
      input.shuffle(Random(i));
      final before = List.of(input);
      final r = const DbscanService().run(input, const GisSettings(points: 4));
      expect(input, before);
      expect(r.clusters, hasLength(2));
      expect(r.clusters.first.members.last.id, 'p4');
      final all = [...r.clusters.expand((c) => c.members), ...r.noise];
      expect(all, unorderedEquals(input));
      expect(all.toSet(), hasLength(input.length));
      expect(() => r.clusters.first.members.clear(), throwsUnsupportedError);
    }
  });
  test('longitude seam and poles', () {
    for (final lat in [0.0, 89.99999]) {
      final r = const DbscanService().run([
        for (final i in [1, 2, 3])
          (id: '$i', lat: lat, lng: i.isOdd ? 179.9999 : -179.9999)
      ]);
      expect(r.clusters.single.radiusMeters, lessThan(20));
    }
  });
}
