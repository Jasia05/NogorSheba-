import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  test('synthetic route matching and ranking with three 1200-segment paths',
      () {
    final paths = [
      for (int i = 0; i < 3; i++)
        Candidate([
          for (int j = 0; j <= 1200; j++)
            LatLng(
                23.7 +
                    .0015 * i * math.sin(math.pi * j / 1200) +
                    .0005 * math.sin(j / 40),
                90.3 + j * .0001)
        ], 13000 + 500.0 * i, 1400 + 60.0 * i)
    ];
    final scorer = RouteScorer();
    for (final count in [100, 500, 1000]) {
      final random = math.Random(2026);
      final hazards = [
        for (int i = 0; i < count; i++)
          road(
              id: 'H-$i',
              severity: 1 + i % 5,
              point: LatLng(23.698 + .007 * random.nextDouble(),
                  90.3 + .12 * random.nextDouble()))
      ];
      final times = <int>[];
      int total = 0;
      for (int i = 0; i < 12; i++) {
        final timer = Stopwatch()..start();
        final c =
            Comparison([for (final p in paths) scorer.evaluate(p, hazards)]);
        final chosen = c.initial;
        timer.stop();
        expect(c.routes, contains(chosen));
        total = c.routes.fold<int>(0, (a, b) => a + b.hits.length);
        if (i > 0) times.add(timer.elapsedMicroseconds);
      }
      times.sort();
      expect(total, greaterThan(0));
      stdout.writeln(
          'ROUTING_BENCH hazards=$count routes=3 segments=3600 matches=$total median_us=${times[5]} max_us=${times.last}');
    }
  });
}
