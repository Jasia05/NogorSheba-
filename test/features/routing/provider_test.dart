import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_application_1/config/network_config.dart';
import 'package:flutter_application_1/features/routing/widgets/planner_tiles.dart';
import 'fixtures.dart';

Map<String, Object> line(
        {Object? points, num distance = 1450.7, num duration = 95.4}) =>
    {
      'geometry': {
        'type': 'LineString',
        'coordinates': points ??
            [
              [90, 23],
              [90.012, 23.001]
            ]
      },
      'distance': distance,
      'duration': duration
    };
String body(List<Object?> rows) => jsonEncode({'code': 'Ok', 'routes': rows});
void main() {
  test('GeoJSON order and full precision costs survive decoding', () {
    final route = parseRoutes(body([line()])).single;
    expect(route.path.first, const LatLng(23, 90));
    expect(route.path.last, const LatLng(23.001, 90.012));
    expect(route.km, closeTo(1.4507, 1e-9));
    expect(route.minutes, closeTo(1.59, 1e-9));
  });
  test('multiple candidates, near-duplicate coordinates and malformed sibling',
      () {
    final routes = parseRoutes(body([
      line(),
      null,
      line(points: [
        [90, 23],
        [90.012001, 23.001]
      ], duration: 90),
      line(points: [
        [90, 23],
        [90.01, 23.02]
      ]),
      {}
    ]));
    expect(routes.length, 2);
    expect(routes.first.seconds, 90);
  });
  test('empty array and NoRoute have a distinct no-route state', () {
    for (final s in [body([]), '{"code":"NoRoute"}', '{"code":"NoSegment"}']) {
      expect(() => parseRoutes(s), throwsA(Problem.noRoute));
    }
  });
  test('bad JSON, code, fields, geometry and measurements', () {
    for (final raw in [
      '{',
      'null',
      '{}',
      '[]',
      '{"code":"Ok","routes":true}',
      body([
        {},
        line()..remove('duration'),
        line()..remove('distance'),
        line()..remove('geometry'),
        line(distance: -1),
        line(duration: 0),
        line(points: []),
        line(points: [
          [0, 0],
          [0, 0]
        ]),
        line(points: [
          [1, 0],
          [180.1, 1]
        ]),
        line(points: [
          [90, 100],
          [0, 1]
        ]),
        line(points: [
          [1, 2],
          [null]
        ]),
        line(points: ['bad'])
      ])
    ]) {
      expect(() => parseRoutes(raw), throwsA(Problem.invalid));
    }
    expect(() => Candidate([origin, end], double.infinity, 1),
        throwsFormatException);
  });
  test('unsupported parameters signal manual retry without alternatives', () {
    expect(() => parseRoutes('{"code":"InvalidOptions"}'),
        throwsA(Problem.unsupported));
    expect(() => parseRoutes('{"code":"InvalidOptions"}', alternatives: false),
        throwsA(Problem.invalid));
  });
  group('mock HTTP', () {
    late DateTime time;
    late int requests;
    late Future<http.Response> Function(http.Request) respond;
    late PublicRouting provider;
    setUp(() {
      time = now;
      requests = 0;
      AppNetwork.enabled = true;
      respond = (_) async => http.Response(body([line()]), 200);
      provider = PublicRouting(
          online: () => true,
          clock: () => time,
          routingGate: RequestGate(),
          searchGate: RequestGate(),
          searchAvailable: true,
          timeout: const Duration(milliseconds: 100),
          client: MockClient((r) {
            requests++;
            return respond(r);
          }));
    });
    tearDown(() {
      provider.close();
      AppNetwork.enabled = false;
    });
    test(
        'only required route information and identifying agent leave the client',
        () async {
      late http.Request sent;
      respond = (r) async {
        sent = r;
        return http.Response(body([line()]), 200);
      };
      expect(await provider.routes(const LatLng(23, 90), const LatLng(24, 91)),
          hasLength(1));
      expect(sent.url.host, 'router.project-osrm.org');
      expect(sent.url.path, '/route/v1/driving/90.0,23.0;91.0,24.0');
      expect(sent.url.queryParameters, {
        'alternatives': 'true',
        'overview': 'full',
        'geometries': 'geojson'
      });
      expect(sent.headers['User-Agent'], contains('NogorSheba'));
      expect(sent.body, isEmpty);
      time = time.add(const Duration(seconds: 2));
      await provider.routes(origin, end, alternatives: false);
      expect(sent.url.queryParameters, isNot(contains('alternatives')));
    });
    test('network switch prevents routing and explicit search', () async {
      AppNetwork.enabled = false;
      await expectLater(provider.routes(origin, end), throwsA(Problem.offline));
      await expectLater(provider.places('Dhaka'), throwsA(Problem.offline));
      expect(requests, 0);
    });
    test('invalid endpoints do not leave device', () async {
      await expectLater(
          provider.routes(origin, origin), throwsA(Problem.samePoint));
      await expectLater(provider.routes(origin, const LatLng(500, 0)),
          throwsA(Problem.invalid));
      expect(requests, 0);
    });
    test('provider errors and invalid payloads never retry automatically',
        () async {
      for (final pair in [
        (503, Problem.provider),
        (404, Problem.provider),
        (200, Problem.invalid)
      ]) {
        respond = (_) async => http.Response('not json', pair.$1);
        await expectLater(provider.routes(origin, end), throwsA(pair.$2));
        time = time.add(const Duration(seconds: 2));
      }
      expect(requests, 3);
    });
    test(
        'manual retry guidance distinguishes unsupported, NoRoute and disconnection',
        () async {
      respond = (_) async => http.Response('{"code":"InvalidQuery"}', 400);
      await expectLater(
          provider.routes(origin, end), throwsA(Problem.unsupported));
      time = time.add(const Duration(seconds: 2));
      respond = (_) async => http.Response('{"code":"NoRoute"}', 400);
      await expectLater(provider.routes(origin, end), throwsA(Problem.noRoute));
      time = time.add(const Duration(seconds: 2));
      respond = (_) async => throw http.ClientException('lost');
      await expectLater(
          provider.routes(origin, end), throwsA(Problem.provider));
    });
    test('timeout terminates a stalled request', () async {
      respond = (_) => Completer<http.Response>().future;
      await expectLater(provider.routes(origin, end), throwsA(Problem.timeout));
      expect(requests, 1);
    });
    test('429 Retry-After blocks manual requests until deadline', () async {
      respond =
          (_) async => http.Response('', 429, headers: {'retry-after': '20'});
      await expectLater(
          provider.routes(origin, end), throwsA(Problem.throttled));
      time = time.add(const Duration(seconds: 19));
      await expectLater(
          provider.routes(origin, end), throwsA(Problem.throttled));
      expect(requests, 1);
      time = time.add(const Duration(seconds: 1));
      respond = (_) async => http.Response(body([line()]), 200);
      await provider.routes(origin, end);
      expect(requests, 2);
    });
    test(
        'explicit geocoding uses limited fields, Unicode and shared throttling',
        () async {
      late Uri url;
      respond = (r) async {
        url = r.url;
        return http.Response.bytes(
            utf8.encode(
                '[{"display_name":"ঢাকা, Dhaka","lat":"23","lon":"90"},{"lat":99}]'),
            200);
      };
      final places = await provider.places('ঢাকা');
      expect(places.single.name, 'ঢাকা, Dhaka');
      expect(
          url.queryParameters, {'q': 'ঢাকা', 'format': 'json', 'limit': '6'});
      await expectLater(provider.places('Other'), throwsA(Problem.throttled));
      expect(requests, 1);
    });
    test('personal-looking search text and unapproved mode rejected locally',
        () async {
      for (final s in ['x@y.com', '01700000000', '০১২৩', 'House 18', 'x']) {
        await expectLater(provider.places(s), throwsA(Problem.privateQuery));
      }
      final off = PublicRouting(online: () => true, searchAvailable: false);
      await expectLater(off.places('Dhaka'), throwsA(Problem.disabled));
      expect(requests, 0);
      off.close();
    });
    test(
        'tile HTTP reuse suppresses repeat downloads and respects network switch',
        () async {
      final tile = TileHttp(MockClient((r) async {
        requests++;
        return http.Response('bytes', 200,
            headers: {'cache-control': 'max-age=500'});
      }));
      final key = Uri.https('example.invalid', '/z/x/y');
      await Future.wait([tile.get(key), tile.get(key)]);
      await tile.get(key);
      expect(requests, 1);
      AppNetwork.enabled = false;
      await expectLater(tile.get(key), throwsA(isA<http.ClientException>()));
      tile.close();
    });
  });
}
