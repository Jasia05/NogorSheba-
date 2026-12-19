import 'dart:math' as math;

import '../../../models/hazard_model.dart';
import 'dbscan_service.dart';

/// Snapshot for analysis. No photos, names, descriptions or witness identifiers.
typedef Observation = ({
  Site site,
  HazardType type,
  int severity,
  int confirmations,
  int witnesses,
  DateTime seen
});

enum RiskLevel { low, moderate, high, critical, insufficient }

enum Factor { average, peak, density, evidence }

class Assessment {
  final Map<HazardType, int> types;
  final int unrated, maximum, confirmations, witnesses, additional;
  final double average;
  final DateTime? latest;
  final bool clockSkew;
  final Map<Factor, double> inputs, contributions;
  final double? score;

  const Assessment._(
      this.types,
      this.unrated,
      this.maximum,
      this.confirmations,
      this.witnesses,
      this.additional,
      this.average,
      this.latest,
      this.clockSkew,
      this.inputs,
      this.contributions,
      this.score);

  bool get hasCriticalMember => maximum == 5;
  RiskLevel get level => classify(score);
  bool get elevated => level == RiskLevel.high || level == RiskLevel.critical;
  Factor? get mainFactor => score == null
      ? null
      : Factor.values
          .reduce((a, b) => contributions[a]! >= contributions[b]! ? a : b);

  static RiskLevel classify(double? score) {
    if (score == null || !score.isFinite || score < 0 || score > 100) {
      return RiskLevel.insufficient;
    }
    if (score >= 75) return RiskLevel.critical;
    if (score >= 50) return RiskLevel.high;
    if (score >= 25) return RiskLevel.moderate;
    return RiskLevel.low;
  }
}

/// Transparent engineering heuristic. Age and type are context only.
class RiskScoringService {
  static const weights = <Factor, double>{
    Factor.average: 50,
    Factor.peak: 25,
    Factor.density: 20,
    Factor.evidence: 5
  };
  static const densityMeters = 50.0;
  static const neighborCap = 5, evidenceCap = 10;
  final DateTime reference;
  const RiskScoringService(this.reference);

  Assessment individual(Observation item) => _score([item], 0);

  /// Each site contributes the fraction of its first five neighbor slots
  /// occupied within a fixed physical radius, independent of DBSCAN settings.
  Assessment cluster(List<Observation> members) {
    if (members.length < 2) return _score(members, 0);
    final index = SpatialIndex(members.map((p) => p.site), densityMeters);
    var occupied = 0;
    for (final p in members) {
      occupied += index
          .neighbors(p.site)
          .where((q) => q.id != p.site.id)
          .take(neighborCap)
          .length;
    }
    return _score(members, occupied / (neighborCap * members.length));
  }

  Assessment _score(List<Observation> items, double density) {
    int rated = 0,
        total = 0,
        maximum = 0,
        confirmations = 0,
        witnesses = 0,
        additional = 0;
    final types = <HazardType, int>{};
    DateTime? latest;
    var skew = false;
    for (final p in items) {
      types[p.type] = (types[p.type] ?? 0) + 1;
      if (p.severity >= 1 && p.severity <= 5) {
        rated++;
        total += p.severity;
        maximum = math.max(maximum, p.severity);
      }
      final count = math.max(0, p.confirmations),
          seen = math.max(0, p.witnesses);
      confirmations += count;
      witnesses += seen;
      additional += math.max(0, count - 1) + seen;
      final future = p.seen.isAfter(reference);
      skew = skew || future;
      final time = future ? reference : p.seen;
      if (latest == null || latest.isBefore(time)) latest = time;
    }
    final average = rated == 0 ? 0.0 : total / rated;
    final inputs = <Factor, double>{
      Factor.average: average / 5,
      Factor.peak: maximum / 5,
      Factor.density: density,
      Factor.evidence: math.min(1.0, additional / evidenceCap)
    };
    final contributions =
        inputs.map((key, value) => MapEntry(key, weights[key]! * value));
    final score = rated == 0
        ? null
        : contributions.values
            .reduce((a, b) => a + b)
            .clamp(0.0, 100.0)
            .toDouble();
    return Assessment._(
        Map.unmodifiable(types),
        items.length - rated,
        maximum,
        confirmations,
        witnesses,
        additional,
        average,
        latest,
        skew,
        Map.unmodifiable(inputs),
        Map.unmodifiable(contributions),
        score);
  }
}
