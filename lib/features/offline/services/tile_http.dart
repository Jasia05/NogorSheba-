import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../../../config/network_config.dart';
import '../../routing/services/routing_provider.dart';
import 'tile_store.dart';

/// Normal HTTP reuse only. The public provider requires an interactive,
/// connected map. No stale-on-error, offline region or prefetch interface.
class TileHttp extends http.BaseClient {
  static final shared = TileStore();
  final TileStore store;
  final DateTime Function() clock;
  final bool Function()? connected;
  final http.Client client;
  final String style;

  TileHttp(this.client,
      {TileStore? store,
      this.clock = DateTime.now,
      this.connected,
      this.style = 'osm-standard-v1'})
      : store = store ?? shared;
  bool get online => AppNetwork.enabled && (connected?.call() ?? true);

  static DateTime? _date(String? text) {
    try {
      return HttpDate.parse(text!);
    } catch (_) {
      return null;
    }
  }

  static DateTime? expiry(Map<String, String> h, DateTime now) {
    final cc = (h['cache-control'] ?? '').toLowerCase();
    if (cc.contains('no-store') ||
        h.containsKey('set-cookie') ||
        (h['vary'] ?? '').toLowerCase().split(',').any(
            (v) => !{'', 'accept-encoding', 'origin'}.contains(v.trim()))) {
      return null;
    }
    if (cc.contains('no-cache')) return now;
    final maxAge =
        RegExp(r'(?:^|,)\s*max-age\s*=\s*"?(\d+)"?\s*(?:,|$)').firstMatch(cc);
    final date = _date(h['date']) ?? now;
    final seconds = int.tryParse(maxAge?.group(1) ?? '');
    if (cc.contains('max-age') && seconds == null) return now;
    final ttl = seconds != null
        ? Duration(seconds: seconds.clamp(0, 31536000))
        : h.containsKey('expires')
            ? (_date(h['expires']) ?? date).difference(date)
            : const Duration(days: 7);
    final age = (int.tryParse(h['age'] ?? '') ?? 0).clamp(0, 31536000);
    final observed = now.difference(date).inSeconds;
    return now
        .add(ttl)
        .subtract(Duration(seconds: observed > age ? observed : age));
  }

  Future<http.Response> _get(
      http.BaseRequest req, String key, int version) async {
    Entry? old;
    try {
      old = await store.read(key);
    } catch (_) {
      old = store.fallback(key);
    }
    if (!online) throw http.ClientException('Offline');
    final now = clock();
    if (old != null && old.until.isAfter(now)) return old.response;
    if (store.blocked?.isAfter(now) == true) {
      throw http.ClientException('Retry later');
    }
    final meta = old?.response.headers;
    if (meta?['etag'] != null) req.headers['If-None-Match'] = meta!['etag']!;
    if (meta?['last-modified'] != null) {
      req.headers['If-Modified-Since'] = meta!['last-modified']!;
    }
    req.headers['User-Agent'] = PublicRouting.agent;
    req.followRedirects = false;
    final reply = await http.Response.fromStream(await client.send(req))
        .timeout(const Duration(seconds: 12));
    if (reply.statusCode == 429 || reply.statusCode == 503) {
      final retry = reply.headers['retry-after'];
      store.blocked = _date(retry) ??
          clock().add(Duration(
              seconds: (int.tryParse(retry ?? '') ?? 60).clamp(1, 86400)));
    }
    if (reply.statusCode == 304 && old == null) {
      throw http.ClientException('No validator');
    }
    final reuse = reply.statusCode == 304;
    final headers = <String, String>{if (reuse) ...old!.response.headers};
    if (reuse) {
      headers.remove('age');
      headers.remove('date');
    }
    headers.addAll(reply.headers);
    final result = reuse
        ? http.Response.bytes(old!.response.bodyBytes, 200, headers: headers)
        : reply;
    final until = expiry(headers, clock());
    final valid = result.statusCode == 200 && result.bodyBytes.isNotEmpty;
    try {
      await store.write(
          key,
          valid && until != null ? (response: result, until: until) : null,
          version);
    } catch (_) {
      store.remember(
          key,
          valid && until != null ? (response: result, until: until) : null,
          version);
    }
    return result;
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (!online || request.method != 'GET') {
      throw http.ClientException('Unavailable');
    }
    final key = '$style|${request.url}';
    final version = store.generation;
    final response = await store.pending.putIfAbsent(
        key,
        () => _get(request, key, version)
                .timeout(const Duration(seconds: 16))
                .whenComplete(() {
              if (store.generation == version) store.pending.remove(key);
            }));
    return http.StreamedResponse(
        Stream.value(response.bodyBytes), response.statusCode,
        headers: response.headers);
  }

  Future<void> discard(Uri url) async {
    final key = '$style|$url';
    store.remember(key, null, store.generation);
    await store.write(key, null, store.generation);
  }

  @override
  void close() => client.close();
}
