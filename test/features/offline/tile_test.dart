import 'dart:io';
import 'package:flutter_application_1/config/network_config.dart';
import 'package:flutter_application_1/features/offline/services/tile_store.dart';
import 'package:flutter_application_1/features/offline/services/tile_http.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final url = Uri.https('map.invalid', '/4/1/2.png');
  late Directory dir;
  late TileStore store;
  late TileHttp tile;
  late DateTime now;
  late bool connected;
  late List<http.Request> calls;
  late http.Response Function(http.Request) response;
  TileStore disk({int limit = 4096, int capacity = 5}) =>
      TileStore(directory: () async => dir, limit: limit, capacity: capacity);
  TileHttp make([String style = 'day']) => TileHttp(MockClient((r) async {
        calls.add(r);
        return response(r);
      }),
          clock: () => now,
          connected: () => connected,
          store: store,
          style: style);
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('osm-http');
    calls = [];
    now = DateTime.utc(2026, 5);
    AppNetwork.enabled = connected = true;
    store = disk();
    response = (_) => http.Response('image', 200,
        headers: {'cache-control': 'max-age=120', 'etag': 'tag'});
    tile = make();
  });
  tearDown(() async {
    tile.close();
    AppNetwork.enabled = false;
    await dir.delete(recursive: true);
  });
  test('parallel and repeated reads issue only one explicit interactive GET',
      () async {
    await Future.wait([tile.get(url), tile.get(url), tile.get(url)]);
    await tile.get(url);
    expect(calls.single.url, url);
    expect(calls.single.headers['User-Agent'], contains('NogorSheba'));
    expect(calls.single.followRedirects, isFalse);
    expect(store.bytes, inInclusiveRange(1, 4096));
  });
  test('persistent hit after client and store restart', () async {
    await tile.get(url);
    store = disk();
    expect((await make().get(url)).body, 'image');
    expect(calls, hasLength(1));
  });
  test('expiry, ETag and 304 refresh reuse the original body', () async {
    await tile.get(url);
    now = now.add(const Duration(seconds: 120));
    response =
        (_) => http.Response('', 304, headers: {'cache-control': 'max-age=30'});
    expect((await tile.get(url)).body, 'image');
    expect(calls.last.headers['If-None-Match'], 'tag');
    await tile.get(url);
    expect(calls, hasLength(2));
  });
  test('no-cache always revalidates with Last-Modified', () async {
    response = (_) => http.Response('a', 200, headers: {
          'last-modified': HttpDate.format(now),
          'cache-control': 'no-cache'
        });
    await tile.get(url);
    await tile.get(url);
    expect(calls.last.headers['If-Modified-Since'], HttpDate.format(now));
  });
  for (final h in [
    {'cache-control': 'no-store'},
    {'vary': '*'},
    {'set-cookie': 'value'}
  ]) {
    test('unsafe response $h is not retained', () async {
      response = (_) => http.Response('x', 200, headers: h);
      await tile.get(url);
      await tile.get(url);
      expect(calls, hasLength(2));
      expect(store.bytes, 0);
    });
  }
  test('Age, Date, Expires, invalid expiry and headerless fallback', () {
    expect(
        TileHttp.expiry(
            {'cache-control': 'public, max-age=50', 'age': '40'}, now),
        now.add(const Duration(seconds: 10)));
    expect(
        TileHttp.expiry({
          'date': HttpDate.format(now),
          'expires': HttpDate.format(now.add(const Duration(hours: 1)))
        }, now),
        now.add(const Duration(hours: 1)));
    expect(TileHttp.expiry({'expires': '0'}, now), now);
    expect(TileHttp.expiry({}, now), now.add(const Duration(days: 7)));
  });
  test('damaged file cannot produce a cache hit', () async {
    await tile.get(url);
    final file = dir.listSync(recursive: true).whereType<File>().single;
    final raw = await file.readAsBytes();
    raw.last ^= 1;
    await file.writeAsBytes(raw);
    expect((await tile.get(url)).body, 'image');
    expect(calls, hasLength(2));
  });
  test('undecodable body can be dropped independently of other tiles',
      () async {
    await tile.get(url);
    await tile.discard(url);
    expect(store.bytes, 0);
  });
  test('capacity evicts least recently read and oversized values are refused',
      () async {
    store = disk(capacity: 2, limit: 900);
    final t = make();
    await t.get(url);
    await t.get(url.resolve('3'));
    await t.get(url);
    await t.get(url.resolve('4'));
    await t.get(url);
    expect(calls, hasLength(3));
    await t.get(url.resolve('3'));
    expect(calls, hasLength(4));
    response = (_) => http.Response('x' * 1000, 200);
    await t.get(url.resolve('5'));
    await t.get(url.resolve('5'));
    expect(store.bytes, lessThanOrEqualTo(900));
    expect(calls, hasLength(6));
  });
  test('clear does not remove other data or revive an in-flight write',
      () async {
    final file = await File('${dir.path}/keep').writeAsString('keep');
    await tile.get(url);
    final previous = store.generation;
    await store.clear();
    await store.write(
        'late', (until: now, response: http.Response('x', 200)), previous);
    expect(store.bytes, 0);
    expect(await file.exists(), isTrue);
    await tile.get(url);
    expect(calls, hasLength(2));
  });
  test('provider, query parameters and styles never alias', () async {
    await tile.get(url);
    await tile.get(url.replace(host: 'second.invalid'));
    await tile.get(url.replace(query: 'v=1'));
    await make('night').get(url);
    expect(calls, hasLength(4));
  });
  test('no offline access to public tiles even with a warm cache', () async {
    await tile.get(url);
    connected = false;
    await expectLater(tile.get(url), throwsA(isA<http.ClientException>()));
    connected = true;
    AppNetwork.enabled = false;
    await expectLater(tile.get(url), throwsA(isA<http.ClientException>()));
    expect(calls, hasLength(1));
  });
  test('429 prevents immediate repeat traffic and failures do not poison cache',
      () async {
    response = (_) => http.Response('', 429, headers: {'retry-after': '60'});
    await tile.get(url);
    await expectLater(tile.get(url), throwsA(isA<http.ClientException>()));
    expect(calls, hasLength(1));
    expect(store.bytes, 0);
  });
}
