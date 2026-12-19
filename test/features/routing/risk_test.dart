import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

void main() {
  final scorer = RouteScorer();
  Exposure assess(List<RoadHazard> hazards) => scorer.evaluate(direct, hazards);
  test('map eligibility uses shared synchronized accepted records only', () {
    final rows = visibleHazards([
      report('ok'),
      report('DEMO-1'),
      report('camera', source: ReportSource.dashcam),
      report('pending', status: ComplaintStatus.pending),
      report('done', status: ComplaintStatus.repaired),
      report('other-local', uploaded: false),
      report('mixed')..statusDirty = true,
      report('failed')..syncStatus = SyncStatus.failed,
      report('dirty')..pendingConfirmations = 1,
      report('invalid', point: const LatLng(91, 0)),
      report(' '),
      report('ambiguous'),
      report('ambiguous', uploaded: false)
    ], citizen);
    expect(rows.single.id, 'ok');
  });
  test('officer scope never expands beyond assigned authority', () {
    const officer = AppUser(
        id: 'o',
        displayName: '',
        role: UserRole.municipality,
        authority: MunicipalityAuthority.rhd);
    expect(
        visibleHazards(
                [report('a'), report('b', area: MunicipalityAuthority.rhd)],
                officer)
            .single
            .id,
        'b');
  });
  test('no inventory, unrated match and measured zero are distinct', () {
    expect(assess([]).level, Band.insufficient);
    for (final s in [0, -1, 6]) {
      final item = assess(visibleHazards([report('r', severity: s)], citizen));
      expect(item.score, isNull);
      expect(item.hits.length, 1);
    }
    final zero = assess([road(point: const LatLng(1, 1))]);
    expect(zero.score, 0);
    expect(zero.nearest, isNull);
  });
  test('on-line severity four yields 50, single low yields lower known risk',
      () {
    final high = assess([road()]);
    expect(high.score, 50);
    expect(high.level, Band.higher);
    expect(high.severe.length, 1);
    expect(assess([road(severity: 1)]).level, Band.lower);
    expect(assess([road(severity: 3)]).level, Band.moderate);
  });
  test('severity and proximity are monotonic', () {
    for (int i = 1; i < 5; i++) {
      expect(assess([road(severity: i + 1)]).score,
          greaterThan(assess([road(severity: i)]).score!));
    }
    expect(
        assess([road(point: const LatLng(.0003, .005))]).score, lessThan(50));
  });
  test('additional confirmations increase burden up to cap', () {
    final h =
        visibleHazards([report('e')..confirmationCount = 99], citizen).single;
    expect(h.evidence, 10);
    expect(assess([h]).score, greaterThan(50));
    expect(assess([h]).score, assess([road(evidence: 100)]).score);
  });
  test('counts, warning set and bounds match unique hits', () {
    final list = [
      road(),
      road(),
      road(id: 'a', severity: 2, type: HazardType.openManhole),
      road(id: 'b', severity: 5)
    ];
    final e = assess(list);
    expect(e.warnings.length, 3);
    expect(e.hits.length, 3);
    expect(e.severe.length, 2);
    expect(e.counts((h) => h.severity)[2], 1);
    expect(e.counts((h) => h.type)[HazardType.roadCrack], 2);
    expect(e.score, assess(list.reversed.toList()).score);
    expect(assess([for (int i = 0; i < 1000; i++) road(id: '$i')]).score,
        inInclusiveRange(0, 100));
  });
  test('same hazard independently matches two routes without length discount',
      () {
    final a = scorer.evaluate(direct, [road(point: origin)]);
    final b = scorer.evaluate(bypass, [road(point: origin)]);
    expect(a.score, b.score);
    expect(b.hits.length, 1);
  });
  test('balanced bypass trades modest extra time for a significant difference',
      () {
    final a = assess([road()]), b = scorer.evaluate(bypass, [road()]);
    final c = Comparison([a, b]);
    expect(c.fastest, a);
    expect(c.shortest, a);
    expect(c.lowest, b);
    expect(c.balanced, b);
    expect(c.timeRatio(b), .1);
    expect(c.extraMeters(b), 88);
    expect(c.meaningful, isTrue);
  });
  test('equal risk ties prefer time then distance then stable signature', () {
    final a = assess([road(point: origin)]);
    final short = scorer
        .evaluate(Candidate(bypass.path, 1100, 120), [road(point: origin)]);
    final tied = scorer
        .evaluate(Candidate(bypass.path, 1112, 100), [road(point: origin)]);
    final c = Comparison([short, a]);
    expect(c.fastest, a);
    expect(c.shortest, short);
    expect(c.lowest, a);
    expect(c.meaningful, isFalse);
    expect(Comparison([a, tied]).lowest, Comparison([tied, a]).lowest);
  });
  test('do not recommend extreme detours on risk alone', () {
    final a = assess([road()]),
        b = scorer.evaluate(Candidate(bypass.path, 5000, 400), [road()]);
    final c = Comparison([a, b]);
    expect(c.lowest, b);
    expect(c.detour(b), isTrue);
    expect(c.balanced, a);
  });
  test('single, missing, mixed unrated and empty candidates', () {
    expect(() => Comparison([]), throwsArgumentError);
    final single = Comparison([
      assess([road()])
    ]);
    expect(single.balanced, isNull);
    expect(single.initial, single.fastest);
    final uncertain = Comparison([
      assess([road(severity: 0)]),
      scorer.evaluate(bypass, [road()])
    ]);
    expect(uncertain.lowest, isNull);
    expect(uncertain.balanced, isNull);
  });
  test('a tiny score change cannot justify recommending a slower route', () {
    final a = assess([road()]),
        b = scorer.evaluate(bypass, [road(point: origin, evidence: 1)]);
    final slower = Comparison([a, b]);
    expect(slower.meaningful, isFalse);
    expect(slower.balanced, a);
    final quick = assess([road(evidence: 1)]),
        marginal = scorer.evaluate(bypass, [road(point: origin)]);
    final c = Comparison([quick, marginal]);
    expect(c.lowest, marginal);
    expect(c.meaningful, isFalse);
    expect(c.balanced, quick);
  });
}
