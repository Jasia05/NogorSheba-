import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';

class BrokenScorer extends RouteScorer {
  @override
  Exposure evaluate(Candidate route, List<RoadHazard> hazards) =>
      throw StateError('local');
}

void main() {
  late HazardStore store;
  late FakeProvider api;
  late Session auth;
  late FakeSecurity backend;
  late Planner c;
  setUp(() {
    store = HazardStore([report('one')]);
    api = FakeProvider();
    auth = Session();
    backend = FakeSecurity();
    c = Planner(
        auth: auth,
        store: store,
        provider: api,
        identity: backend,
        clock: () => now);
  });
  tearDown(() async {
    if (!api.closed) c.dispose();
    await backend.events.close();
  });
  test(
      'one request for simultaneous taps and unchanged pair, explicit refresh allowed',
      () async {
    await Future.wait([c.plan(), c.plan()]);
    await c.plan();
    expect(api.calls, 1);
    expect(c.selected!.route, bypass);
    expect(c.retrieved, now);
    await c.plan(refresh: true);
    expect(api.calls, 2);
  });
  for (final stop in Stop.values) {
    test('changing $stop invalidates route and stale completion', () async {
      final gate = Completer<List<Candidate>>();
      api.answer = () => gate.future;
      final old = c.plan();
      c.edit(stop);
      c.locate((point: origin, name: 'public'));
      expect(c.loading, isFalse);
      expect(c.selected, isNull);
      api.answer = () async => [bypass];
      await c.plan();
      gate.complete([direct]);
      await old;
      expect(c.selected!.route, bypass);
      expect(c.comparison!.routes.length, 1);
    });
  }
  test('selected route survives repair and recalculation across all candidates',
      () async {
    await c.plan();
    expect(c.comparison!.fastest.severe.length, 1);
    c.choose(c.comparison!.fastest);
    expect(c.selected!.route, direct);
    store.updateStatus(store.all.first,
        status: ComplaintStatus.repaired, now: now);
    expect(c.hazards, isEmpty);
    expect(c.selected!.route, direct);
    expect(c.comparison!.routes.every((e) => e.hits.isEmpty), isTrue);
    store.loadDemoData([report('two')]);
    expect(c.comparison!.balanced!.route, bypass);
    expect(c.selected!.route, direct);
    expect(api.calls, 1);
  });
  test('account change blocks pending private results and old details',
      () async {
    final gate = Completer<List<Candidate>>();
    api.answer = () => gate.future;
    final work = c.plan();
    expect(c.canOpen('one'), isTrue);
    auth.use('b');
    gate.complete([direct]);
    await work;
    expect(c.active, isFalse);
    expect(c.canOpen('one'), isFalse);
    expect(c.hazards, isEmpty);
    expect(c.comparison, isNull);
    expect(c.loading, isFalse);
  });
  test('UID mismatch and logout invalidate already loaded state', () async {
    await c.plan();
    backend.switchTo('b');
    expect(c.selected, isNull);
    expect(c.active, isFalse);
    final mismatch = Planner(
        auth: auth, identity: backend, store: store, provider: FakeProvider());
    await mismatch.plan();
    expect(mismatch.active, isFalse);
    expect(mismatch.hazards, isEmpty);
    mismatch.dispose();
  });
  test('old account place search and query cache expire', () async {
    await c.search('Public');
    expect(c.results, isNotEmpty);
    auth.use(null);
    expect(c.results, isEmpty);
    expect(c.active, isFalse);
    expect(api.closed, isTrue);
  });
  test('dispose while pending suppresses notifications', () async {
    final gate = Completer<List<Candidate>>();
    api.answer = () => gate.future;
    final work = c.plan();
    c.dispose();
    gate.complete([direct]);
    await work;
    expect(c.selected, isNull);
    expect(api.closed, isTrue);
  });
  test('offline prior route works locally for identical endpoints only',
      () async {
    await c.plan();
    api.enabled = false;
    await c.plan();
    expect(c.previous, isTrue);
    expect(c.problem, Problem.offline);
    store.updateStatus(store.all.first,
        status: ComplaintStatus.repaired, now: now);
    expect(c.selected!.level, Band.insufficient);
    c.locate((point: end, name: 'end'));
    await c.plan();
    expect(c.selected, isNull);
    expect(c.previous, isFalse);
    expect(api.calls, 1);
  });
  test('provider failure keeps prior result labeled and NoRoute clears it',
      () async {
    await c.plan();
    api.answer = () async => throw Problem.timeout;
    await c.plan(refresh: true);
    expect(c.previous, isTrue);
    expect(c.problem, Problem.timeout);
    expect(c.loading, isFalse);
    api.answer = () async => [];
    await c.plan();
    expect(c.selected, isNull);
    expect(c.problem, Problem.noRoute);
    expect(c.loading, isFalse);
  });
  test('single route fallback requires a separate explicit retry', () async {
    api.answer = () async => throw Problem.unsupported;
    await c.plan();
    expect(api.calls, 1);
    api.answer = () async => [direct];
    await c.plan();
    expect(api.lastAlternatives, isFalse);
    expect(c.comparison!.lowest, isNull);
  });
  test('local analysis errors and retries are isolated from provider',
      () async {
    final bad = Planner(
        auth: auth,
        identity: backend,
        store: store,
        provider: api,
        scorer: BrokenScorer());
    await bad.plan();
    expect(bad.problem, Problem.analysis);
    await bad.plan();
    expect(api.calls, 1);
    bad.dispose();
    c.dispose();
  });
  test('typing, cached resubmission and repeated presses suppress requests',
      () async {
    for (int i = 0; i < 10; i++) {
      c.edit();
    }
    expect(api.searches, 0);
    await Future.wait([c.search('Place'), c.search('Place')]);
    await c.search(' PLACE ');
    expect(api.searches, 1);
    expect(c.results.single.name, 'Place');
  });
  test('geocoding cannot cross endpoint or text edits', () async {
    final gate = Completer<List<Place>>();
    api.lookup = (_) => gate.future;
    final task = c.search('Old');
    c.edit(Stop.start);
    api.lookup = (s) async => [(name: s, point: mid)];
    await c.search('New');
    gate.complete([(name: 'Old', point: origin)]);
    await task;
    expect(c.results.single.name, 'New');
    expect(c.searching, isFalse);
  });
  test('empty, failed and recovered geocoding clears loading', () async {
    api.lookup = (_) async => throw Problem.provider;
    await c.search('error');
    expect(c.searchProblem, Problem.provider);
    api.lookup = (_) async => [];
    await c.search('empty');
    expect(c.submitted, isTrue);
    expect(c.results, isEmpty);
    expect(c.searching, isFalse);
    expect(c.searchProblem, isNull);
  });
  test('public search can be disabled mid-session without a new build',
      () async {
    final gate = Completer<List<Place>>();
    api.lookup = (_) => gate.future;
    final task = c.search('Park');
    c.stopSearch();
    gate.complete([(name: 'Park', point: mid)]);
    await task;
    expect(c.results, isEmpty);
    expect(c.searching, isFalse);
    await c.search('Park');
    expect(api.searches, 1);
  });
}
