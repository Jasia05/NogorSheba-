import '../../../models/hazard_model.dart';
import '../services/dbscan_service.dart';
import '../services/risk_scoring_service.dart';

typedef RatedSite = ({Observation item, Assessment risk});
typedef Zone = ({
  SpatialCluster area,
  Assessment risk,
  List<RatedSite> members
});

class AnalysisResult {
  final List<Zone> zones;
  final List<RatedSite> singles;
  final int rejected;
  late final List<RatedSite> visible =
      List.unmodifiable([...singles, for (final z in zones) ...z.members]);
  late final List<Zone> ranked =
      List.unmodifiable(zones.where((z) => z.risk.elevated));
  AnalysisResult(List<Zone> groups, List<RatedSite> noise, this.rejected)
      : zones = List.unmodifiable(groups),
        singles = List.unmodifiable(noise);
}

class GisFilter {
  final Set<HazardType> types;
  final Set<int> ratings;
  final Set<RiskLevel> levels;
  final bool showSingles;
  const GisFilter(
      {this.types = const {},
      this.ratings = const {},
      this.levels = const {},
      this.showSingles = true});
  bool get active =>
      types.isNotEmpty ||
      ratings.isNotEmpty ||
      levels.isNotEmpty ||
      !showSingles;
  bool accepts(Observation p) =>
      (types.isEmpty || types.contains(p.type)) &&
      (ratings.isEmpty ||
          ratings
              .contains(p.severity >= 1 && p.severity <= 5 ? p.severity : 0));
  bool shows(Assessment risk) => levels.isEmpty || levels.contains(risk.level);
}

typedef AnalysisInput = ({
  List<Observation> items,
  GisFilter filter,
  GisSettings settings,
  DateTime now
});

/// Prefer the latest valid observation of a repeated ID. Break timestamp ties
/// independently of stream order. Distinct IDs at one location remain separate.
int _compare(Observation a, Observation b) {
  final id = a.site.id.compareTo(b.site.id);
  if (id != 0) return id;
  final time = b.seen.compareTo(a.seen);
  if (time != 0) return time;
  for (final value in [
    a.site.lat.compareTo(b.site.lat),
    a.site.lng.compareTo(b.site.lng),
    b.severity.compareTo(a.severity),
    a.type.index.compareTo(b.type.index),
    b.confirmations.compareTo(a.confirmations),
    b.witnesses.compareTo(a.witnesses)
  ]) {
    if (value != 0) return value;
  }
  return 0;
}

int _priority(Assessment a, Assessment b) =>
    (b.score ?? -1).compareTo(a.score ?? -1);
int _siteOrder(RatedSite a, RatedSite b) {
  final order = _priority(a.risk, b.risk);
  return order != 0 ? order : a.item.site.id.compareTo(b.item.site.id);
}

AnalysisResult analyzeHazards(AnalysisInput input) {
  final sorted = input.items.where((p) => validSite(p.site)).toList()
    ..sort(_compare);
  final unique = <String, Observation>{};
  for (final p in sorted) {
    unique.putIfAbsent(p.site.id, () => p);
  }
  final sites =
      unique.values.where(input.filter.accepts).map((p) => p.site).toList();
  final scan = const DbscanService().run(sites, input.settings);
  final scorer = RiskScoringService(input.now);
  RatedSite rate(Site site) {
    final item = unique[site.id]!;
    return (item: item, risk: scorer.individual(item));
  }

  final zones = <Zone>[];
  for (final area in scan.clusters) {
    final members = area.members.map(rate).toList()..sort(_siteOrder);
    final risk = scorer.cluster(members.map((m) => m.item).toList());
    if (input.filter.shows(risk)) {
      zones.add((
        area: area,
        risk: risk,
        members: List<RatedSite>.unmodifiable(members)
      ));
    }
  }
  zones.sort((a, b) {
    final order = _priority(a.risk, b.risk);
    if (order != 0) return order;
    final count = b.members.length.compareTo(a.members.length);
    return count != 0 ? count : a.area.number.compareTo(b.area.number);
  });
  final singles = input.filter.showSingles
      ? (scan.noise.map(rate).where((s) => input.filter.shows(s.risk)).toList()
        ..sort(_siteOrder))
      : <RatedSite>[];
  return AnalysisResult(zones, singles, input.items.length - unique.length);
}
