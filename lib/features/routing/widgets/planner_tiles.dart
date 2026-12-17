import 'dart:async';
import 'dart:io' show HttpDate;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import '../../../config/app_theme.dart';
import '../../../config/network_config.dart';
import '../services/routing_provider.dart';

/// Bounded HTTP response reuse for visible tiles in the running app.
/// No prefetch, disk storage, region downloads or offline tile service.
class TileHttp extends http.BaseClient {
  final http.Client client;
  TileHttp(this.client);
  static final _cache = <Uri, ({DateTime until, http.Response response})>{};
  static final _pending = <Uri, Future<http.Response>>{};
  static DateTime? _blocked;
  static DateTime? _date(String? header) {
    try {
      return HttpDate.parse(header!);
    } catch (_) {
      return null;
    }
  }

  Future<http.Response> _fetch(http.BaseRequest req) async {
    final uri = req.url;
    final old = _cache[uri];
    final now = DateTime.now();
    if (old != null && old.until.isAfter(now)) return old.response;
    if (_blocked?.isAfter(now) == true) {
      throw http.ClientException('Rate limited');
    }
    final tag = old?.response.headers['etag'];
    if (tag != null) req.headers['If-None-Match'] = tag;
    req.headers['User-Agent'] = PublicRouting.agent;
    req.followRedirects = false;
    final reply = await http.Response.fromStream(await client.send(req));
    if (reply.statusCode == 429 || reply.statusCode == 503) {
      final retry = reply.headers['retry-after'];
      _blocked = _date(retry) ??
          now.add(Duration(seconds: int.tryParse(retry ?? '') ?? 60));
    }
    final result =
        reply.statusCode == 304 && old != null ? old.response : reply;
    final headers = {...result.headers, ...reply.headers};
    final cc = headers['cache-control'] ?? '';
    final seconds =
        int.tryParse(RegExp(r'max-age=(\d+)').firstMatch(cc)?.group(1) ?? '');
    if (result.statusCode == 200 && !cc.contains('no-store')) {
      final until = cc.contains('no-cache')
          ? now
          : seconds == null
              ? _date(headers['expires']) ?? now.add(const Duration(days: 7))
              : now.add(Duration(
                  seconds:
                      seconds - (int.tryParse(headers['age'] ?? '') ?? 0)));
      if (_cache.length >= 512) _cache.remove(_cache.keys.first);
      _cache[uri] = (until: until, response: result);
    } else {
      _cache.remove(uri);
    }
    return result;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (!AppNetwork.enabled) throw http.ClientException('Offline');
    final key = request.url;
    final response = await _pending.putIfAbsent(
        key,
        () => _fetch(request)
                .timeout(const Duration(seconds: 12))
                .whenComplete(() {
              _pending.remove(key);
            }));
    return http.StreamedResponse(
        Stream.value(response.bodyBytes), response.statusCode,
        headers: response.headers);
  }

  @override
  void close() => client.close();
}

class PlannerTiles extends StatefulWidget {
  const PlannerTiles({super.key});
  @override
  State<PlannerTiles> createState() => _TileState();
}

class _TileState extends State<PlannerTiles> {
  late final provider = NetworkTileProvider(
      httpClient: TileHttp(http.Client()), silenceExceptions: true);
  @override
  Widget build(BuildContext context) => AppNetwork.enabled
      ? TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          tileProvider: provider,
          panBuffer: 0,
          maxNativeZoom: 19,
          userAgentPackageName: 'bd.nogorsheba.app',
          tileBuilder: pal.isDark ? darkModeTileBuilder : null)
      : const SizedBox.shrink();
}
