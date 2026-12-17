import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpDate;
import 'package:http/http.dart' as http;
import '../../../config/network_config.dart';
import '../models/route_data.dart';
import 'arc_index.dart';

abstract interface class RoutingProvider {
  bool get enabled;
  bool get searchAvailable;
  Future<List<Candidate>> routes(LatLng from, LatLng to,
      {bool alternatives = true});
  Future<List<Place>> places(String query);
  void close();
}

/// One in-flight operation and one request start per second per provider,
/// shared across planner instances in this process. No queued retries.
class RequestGate {
  bool _busy = false;
  DateTime? _until;
  Future<http.Response> run(DateTime Function() clock,
      Future<http.Response> Function() action) async {
    final now = clock();
    if (_busy || _until?.isAfter(now) == true) throw Problem.throttled;
    _until = now.add(const Duration(seconds: 1));
    _busy = true;
    try {
      final response = await action();
      final retry = response.headers['retry-after'];
      if (response.statusCode == 429 ||
          retry != null && response.statusCode == 503) {
        final after = clock();
        DateTime resume = after.add(const Duration(minutes: 1));
        if (retry != null) {
          try {
            final seconds = int.tryParse(retry);
            resume = seconds == null
                ? HttpDate.parse(retry)
                : after.add(Duration(seconds: seconds));
          } catch (_) {/* Keep conservative delay on malformed advice. */}
        }
        if (resume.isAfter(_until!)) _until = resume;
        throw Problem.throttled;
      }
      return response;
    } finally {
      _busy = false;
    }
  }
}

Object? _json(String body) {
  try {
    return jsonDecode(body);
  } on FormatException {
    throw Problem.invalid;
  }
}

List<Candidate> parseRoutes(String body, {bool alternatives = true}) {
  final data = _json(body);
  if (data is! Map) throw Problem.invalid;
  if (data['code'] == 'NoRoute' || data['code'] == 'NoSegment') {
    throw Problem.noRoute;
  }
  if (alternatives &&
      const ['InvalidOptions', 'InvalidQuery', 'InvalidValue']
          .contains(data['code'])) {
    throw Problem.unsupported;
  }
  if (data['code'] != 'Ok' || data['routes'] is! List) throw Problem.invalid;
  final rows = data['routes'] as List;
  if (rows.isEmpty) throw Problem.noRoute;
  final result = <String, Candidate>{};
  for (final row in rows) {
    if (row is! Map || row['distance'] is! num || row['duration'] is! num) {
      continue;
    }
    final g = row['geometry'];
    if (g is! Map || g['type'] != 'LineString' || g['coordinates'] is! List) {
      continue;
    }
    try {
      final points = (g['coordinates'] as List).map((pair) {
        if (pair is! List ||
            pair.length < 2 ||
            pair[0] is! num ||
            pair[1] is! num) {
          throw const FormatException();
        }
        return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
      }).toList();
      final c = Candidate(points, (row['distance'] as num).toDouble(),
          (row['duration'] as num).toDouble());
      final prior = result[c.signature];
      if (prior == null ||
          c.seconds < prior.seconds ||
          c.seconds == prior.seconds && c.meters < prior.meters) {
        result[c.signature] = c;
      }
    } on FormatException {
      continue;
    }
  }
  if (result.isEmpty) throw Problem.invalid;
  return List.unmodifiable(result.values);
}

class PublicRouting implements RoutingProvider {
  static const agent = 'NogorSheba/1.0 (bd.nogorsheba.app)';
  static final _osrm = RequestGate(), _search = RequestGate();
  final RequestGate routingGate, searchGate;
  final DateTime Function() clock;
  final Duration timeout;
  final String endpoint;
  final bool Function() online;
  @override
  final bool searchAvailable;
  http.Client? _client;
  bool _closed = false;
  PublicRouting(
      {http.Client? client,
      required this.online,
      this.clock = DateTime.now,
      this.timeout = const Duration(seconds: 10),
      this.endpoint = 'https://router.project-osrm.org/route/v1/driving/',
      this.searchAvailable =
          const bool.fromEnvironment('NOGORSHEBA_SINGLE_TESTER'),
      RequestGate? routingGate,
      RequestGate? searchGate})
      : _client = client,
        routingGate = routingGate ?? _osrm,
        searchGate = searchGate ?? _search;
  @override
  bool get enabled => !_closed && AppNetwork.enabled && online();
  @override
  void close() {
    _closed = true;
    _client?.close();
  }

  Future<String> _request(Uri uri, RequestGate gate,
      {bool routing = false}) async {
    if (!enabled) throw Problem.offline;
    try {
      Future<http.Response> fetch() async {
        final request = http.Request('GET', uri)..followRedirects = false;
        request.headers
            .addAll({'User-Agent': agent, 'Accept': 'application/json'});
        final stream = await (_client ??= http.Client()).send(request);
        return http.Response.fromStream(stream);
      }

      final res = await gate.run(clock, () => fetch().timeout(timeout));
      if (!enabled) throw Problem.offline;
      if (res.statusCode != 200 && !(routing && res.statusCode == 400)) {
        throw Problem.provider;
      }
      return utf8.decode(res.bodyBytes);
    } on Problem {
      rethrow;
    } on TimeoutException {
      throw Problem.timeout;
    } on FormatException {
      throw Problem.invalid;
    } catch (_) {
      throw enabled ? Problem.provider : Problem.offline;
    }
  }

  @override
  Future<List<Candidate>> routes(LatLng from, LatLng to,
      {bool alternatives = true}) async {
    if (!validPoint(from) || !validPoint(to)) throw Problem.invalid;
    if (from == to) throw Problem.samePoint;
    final uri = Uri.parse(
            '$endpoint${from.longitude},${from.latitude};${to.longitude},${to.latitude}')
        .replace(queryParameters: {
      if (alternatives) 'alternatives': 'true',
      'overview': 'full',
      'geometries': 'geojson'
    });
    return parseRoutes(await _request(uri, routingGate, routing: true),
        alternatives: alternatives);
  }

  @override
  Future<List<Place>> places(String query) async {
    if (!searchAvailable) throw Problem.disabled;
    final q = query.trim();
    if (q.length < 2 ||
        q.length > 80 ||
        !RegExp(r"^[A-Za-z\u0980-\u09ff ,.'-]+$").hasMatch(q) ||
        RegExp('[০-৯]').hasMatch(q)) {
      throw Problem.privateQuery;
    }
    final uri = Uri.https('nominatim.openstreetmap.org', '/search',
        {'q': q, 'format': 'json', 'limit': '6'});
    final list = _json(await _request(uri, searchGate));
    if (list is! List) throw Problem.invalid;
    final output = <Place>[];
    for (final row in list.take(6)) {
      if (row is! Map || row['display_name'] is! String) continue;
      final lat = double.tryParse('${row['lat']}'),
          lon = double.tryParse('${row['lon']}');
      if (lat == null || lon == null) continue;
      final p = LatLng(lat, lon);
      final name = (row['display_name'] as String).trim();
      if (validPoint(p) && name.isNotEmpty) output.add((point: p, name: name));
    }
    if (output.isEmpty && list.isNotEmpty) throw Problem.invalid;
    return output;
  }
}
