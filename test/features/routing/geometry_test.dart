import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  double deg(double meters) => meters / earthRadius * 180 / math.pi;
  final index = direct.index;
  test('projection inside a segment, exact on-road and 20 metres north', () {
    expect(index.distance(mid), closeTo(0, 1e-7));
    expect(index.distance(LatLng(deg(20), .005)), closeTo(20, 1e-6));
  });
  test('past either end uses the closest endpoint', () {
    expect(index.distance(LatLng(0, -deg(8))), closeTo(8, 1e-6));
    expect(index.distance(LatLng(0, .01 + deg(11))), closeTo(11, 1e-6));
  });
  test('closed 40 m boundary and configurable corridor', () {
    expect(
        index.distance(LatLng(deg(40), .005), within: 40), closeTo(40, 1e-6));
    expect(index.distance(LatLng(deg(40.01), .005), within: 40), isNull);
    expect(
        RouteScorer(corridor: 30)
            .evaluate(direct, [road(point: LatLng(deg(35), .005))]).hits,
        isEmpty);
    expect(() => RouteScorer(corridor: 0), throwsArgumentError);
  });
  test('empty and singleton paths have no segment', () {
    for (final path in <List<LatLng>>[
      [],
      [origin]
    ]) {
      expect(ArcIndex(path).distance(origin), isNull);
    }
  });
  test('zero-length edge behaves as point and repeats never double count', () {
    expect(ArcIndex([origin, origin]).distance(LatLng(deg(9), 0)),
        closeTo(9, 1e-6));
    final r = Candidate([origin, origin, mid, mid, end, origin], 2000, 180);
    expect(RouteScorer().evaluate(r, [road(), road()]).hits.length, 1);
  });
  test('latitude changes physical longitude scale', () {
    for (final lat in [0.0, 60.0, 80.0]) {
      final d = ArcIndex([LatLng(lat, 0), LatLng(lat + 1, 0)])
          .distance(LatLng(lat, deg(100)));
      expect(d, closeTo(100 * math.cos(lat * math.pi / 180), .001));
    }
  });
  test('antimeridian takes the short arc, long polar arc reaches pole', () {
    final crossing = ArcIndex(const [LatLng(0, 179), LatLng(0, -179)]);
    expect(crossing.distance(const LatLng(0, 180)), closeTo(0, 1e-6));
    expect(crossing.distance(origin), greaterThan(19000000));
    expect(
        ArcIndex(const [LatLng(75, -90), LatLng(75, 90)])
            .distance(const LatLng(90, 0)),
        lessThan(1e-6));
    expect(
        () => ArcIndex(const [origin, LatLng(0, 180)]), throwsFormatException);
  });
  test('reject bad coordinates and nonfinite corridor', () {
    for (final p in const [
      LatLng(double.nan, 1),
      LatLng(100, 0),
      LatLng(0, 181)
    ]) {
      expect(index.distance(p), isNull);
      expect(() => ArcIndex([origin, p]), throwsFormatException);
    }
    expect(() => RouteScorer(corridor: double.infinity), throwsArgumentError);
  });
  test('spatial pruning agrees with exhaustive segment minima', () {
    final points = [
      for (int i = 0; i <= 160; i++)
        LatLng(23 + .002 * math.sin(i / 7), 90 + i * .0001)
    ];
    final tree = ArcIndex(points);
    for (int i = 1; i < 160; i += 3) {
      final q = LatLng(points[i].latitude + .0004, points[i].longitude);
      final full = [
        for (int j = 1; j < points.length; j++)
          ArcIndex([points[j - 1], points[j]]).distance(q)!
      ].reduce(math.min);
      expect(tree.distance(q), closeTo(full, 1e-6));
      if (full > 40) {
        expect(tree.distance(q, within: 40), isNull);
      } else {
        expect(tree.distance(q, within: 40), closeTo(full, 1e-6));
      }
    }
  });
}
