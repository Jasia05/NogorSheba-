import 'package:flutter_application_1/features/gis/services/risk_scoring_service.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime.utc(2026, 1, 1);
final scorer = RiskScoringService(now);
Observation entry(int id,
        {int rate = 3,
        int count = 1,
        int witnesses = 0,
        int days = 0,
        HazardType type = HazardType.roadCrack,
        double shift = 0}) =>
    (
      site: (id: '$id', lat: 24.37 + shift, lng: 88.6),
      severity: rate,
      confirmations: count,
      witnesses: witnesses,
      type: type,
      seen: now.add(Duration(days: days))
    );

void main() {
  test('rated minimum and no evidence',
      () => expect(scorer.individual(entry(1, rate: 1, count: 0)).score, 15));
  test(
      'all caps reach 100',
      () => expect(
          scorer
              .cluster(List.generate(6, (i) => entry(i, rate: 5, count: 5)))
              .score,
          100));
  test('approved numerical example and normalization', () {
    final r = scorer.cluster([
      entry(1),
      entry(2, rate: 4, count: 4),
      entry(3, rate: 5, witnesses: 1)
    ]);
    expect(r.score, 75);
    expect(r.contributions, {
      Factor.average: 40,
      Factor.peak: 25,
      Factor.density: 8,
      Factor.evidence: 2
    });
    expect(r.inputs.values, everyElement(inInclusiveRange(0, 1)));
    expect(r.confirmations, 6);
    expect(r.additional, 4);
    expect(r.witnesses, 1);
  });
  test('severity monotone', () {
    for (int i = 1; i <= 5; i++) {
      expect(scorer.individual(entry(1, rate: i)).score, 15 * i);
    }
  });
  test('density uses physical distances', () {
    final near = scorer.cluster([entry(1), entry(2)]);
    final far = scorer.cluster([entry(1), entry(2, shift: 0.001)]);
    expect(near.score! - far.score!, 4);
  });
  test('mixed categories have no hidden weight', () {
    final r =
        scorer.cluster([entry(1), entry(2, type: HazardType.openManhole)]);
    expect(r.types.length, 2);
    expect(r.score, scorer.cluster([entry(1), entry(2)]).score);
  });
  test('base submission excluded per item, negative counts clamped', () {
    final r = scorer.cluster(
        [entry(1, count: -2, witnesses: 2), entry(2, count: 3, witnesses: -5)]);
    expect(r.additional, 4);
    expect(r.contributions[Factor.evidence], 2);
  });
  test('confirmation monotonicity and saturation', () {
    for (var i = 0; i < 30; i++) {
      expect(scorer.individual(entry(1, count: 1 + i)).score,
          45 + i.clamp(0, 10) / 2);
    }
  });
  test('age never discounts unresolved harm',
      () => expect(scorer.individual(entry(1, days: -500)).score, 45));
  test('latest observation and future clamp', () {
    final r = scorer.cluster([entry(1, days: -1), entry(2, days: 2)]);
    expect(r.latest, now);
    expect(r.clockSkew, isTrue);
  });
  test(
      'unknown type with rating',
      () => expect(
          scorer.individual(entry(1, type: HazardType.unknown)).score, 45));
  test('missing or invalid severity', () {
    for (final i in [-1, 6]) {
      expect(scorer.individual(entry(1, rate: i)).score, isNull);
    }
  });
  test(
      'unrated remains insufficient despite many confirmations',
      () => expect(scorer.individual(entry(1, rate: 0, count: 999)).level,
          RiskLevel.insufficient));
  test('boundaries use full precision', () {
    for (final e in {
      0.0: RiskLevel.low,
      24.999: RiskLevel.low,
      25.0: RiskLevel.moderate,
      49.999: RiskLevel.moderate,
      50.0: RiskLevel.high,
      74.999: RiskLevel.high,
      75.0: RiskLevel.critical,
      100.0: RiskLevel.critical,
      double.infinity: RiskLevel.insufficient,
      double.nan: RiskLevel.insufficient
    }.entries) {
      expect(Assessment.classify(e.key), e.value);
    }
  });
  test(
      'isolated severe report critical',
      () => expect(
          scorer.individual(entry(1, rate: 5)).level, RiskLevel.critical));
  test('peak warning survives mixed severity', () {
    final r = scorer.cluster([
      entry(0, rate: 5),
      entry(1, rate: 0),
      for (var i = 2; i <= 5; i++) entry(i, rate: 1)
    ]);
    expect(r.average, 1.8);
    expect(r.unrated, 1);
    expect(r.maximum, 5);
    expect(r.hasCriticalMember, isTrue);
  });
  test('empty cluster', () {
    final r = scorer.cluster([]);
    expect(r.level, RiskLevel.insufficient);
    expect(r.mainFactor, isNull);
    expect(r.latest, isNull);
  });
  test('deterministic', () {
    final m = [entry(0), entry(1, rate: 5)];
    expect(scorer.cluster(m).score, scorer.cluster(m.reversed.toList()).score);
  });
  test('immutability', () {
    final m = List<Observation>.unmodifiable([entry(1), entry(2)]);
    final r = scorer.cluster(m);
    expect(() => r.inputs.clear(), throwsUnsupportedError);
    expect(m.first.severity, 3);
  });
  test('finite components on empty and unrated', () {
    for (final r in [
      scorer.cluster([]),
      scorer.individual(entry(0, rate: 0))
    ]) {
      expect(r.inputs.values.every((x) => x.isFinite), isTrue);
    }
  });
  test('explanation reflects actual largest contribution', () {
    final r = scorer.cluster(List.generate(6, (i) => entry(i, rate: 1)));
    expect(r.mainFactor, Factor.density);
    expect(r.contributions.values.reduce((a, b) => a + b), r.score);
  });
}
