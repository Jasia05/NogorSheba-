import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/offline/services/notice_policy.dart';
import 'package:flutter_application_1/features/gis/models/gis_analysis.dart';
import 'package:flutter_application_1/features/gis/services/dbscan_service.dart';
import '../analytics/fixtures.dart';
import 'notifications_test.dart' show fix;

void main() {
  for (final n in [100, 500, 1000]) {
    test('synthetic cached reports n=$n', () {
      final rows = List.generate(
          n, (i) => report(i, status: ComplaintStatus.inProgress, severity: 4));
      final input = (
        items: [
          for (int i = 0; i < n; i++)
            (
              site: (
                id: '$i',
                lat: 23.8 + (i ~/ 20) * .00025,
                lng: 90.2 + (i % 20) * .00025
              ),
              type: HazardType.roadCrack,
              severity: 4,
              confirmations: 1,
              witnesses: 0,
              seen: jan
            )
        ],
        settings: const GisSettings(),
        filter: const GisFilter(),
        now: now
      );
      final point = fix();
      int median(int Function() fn, int expected) {
        final samples = <int>[];
        for (int i = 0; i < 8; i++) {
          final watch = Stopwatch()..start();
          final result = fn();
          watch.stop();
          expect(result, expected);
          if (i > 0) samples.add(watch.elapsedMicroseconds);
        }
        samples.sort();
        return samples[3];
      }

      final gis = median(() => analyzeHazards(input).visible.length, n);
      final analytics = median(() => analyze(rows).rows.length, n);
      final nearby = median(
          () => ProximityPolicy().evaluate(rows, citizen, point, now,
                      foreground: true,
                      ride: false,
                      enabled: true,
                      permitted: true) ==
                  null
              ? 0
              : 1,
          1);
      debugPrint(
          'P5_BENCH n=$n gis_us=$gis analytics_us=$analytics nearby_us=$nearby rss=${ProcessInfo.currentRss}');
    });
  }
}
