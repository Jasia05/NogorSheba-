import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

typedef Entry = ({DateTime until, http.Response response});

/// A directory of disposable public responses. No account, GPS, route or
/// search data. Serialize file operations but never hold the queue over HTTP.
class TileStore {
  TileStore(
      {this.directory = getTemporaryDirectory,
      this.limit = 32 * 1024 * 1024,
      this.capacity = 1024});
  final Future<Directory> Function() directory;
  final int limit, capacity;
  static const maxEntry = 512 * 1024;
  final _sizes = <String, int>{};
  int bytes = 0;
  Directory? _dir;
  Future<void> _tail = Future.value();
  int generation = 0;
  final pending = <String, Future<http.Response>>{};
  // Bounded fallback for platforms without a writable cache directory.
  final _memory = <String, Entry>{};
  Entry? fallback(String key) => _memory[key];
  void remember(String key, Entry? value, int version) {
    if (generation != version) return;
    _memory.remove(key);
    if (value == null || value.response.bodyBytes.length > 64 * 1024) return;
    if (_memory.length >= 64) _memory.remove(_memory.keys.first);
    _memory[key] = value;
  }

  DateTime? blocked;

  Future<T> _serial<T>(Future<T> Function() work) {
    final result = _tail.then((_) => work());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _open() async {
    if (_dir != null) return;
    final folder = Directory('${(await directory()).path}/osm-http-v1');
    await folder.create(recursive: true);
    final files = <String, FileStat>{};
    await for (final f in folder.list(followLinks: false)) {
      if (f is File && f.path.endsWith('.tile')) {
        final path = '${folder.path}/${f.uri.pathSegments.last}';
        files[path] = await f.stat();
      }
    }
    final paths = files.keys.toList()
      ..sort((a, b) => files[a]!.modified.compareTo(files[b]!.modified));
    for (final path in paths) {
      _sizes[path] = files[path]!.size;
    }
    bytes = _sizes.values.fold(0, (a, b) => a + b);
    await _trim();
    _dir = folder;
  }

  String _path(String key) =>
      '${_dir!.path}/${base64Url.encode(utf8.encode(key))}.tile';
  Future<void> _remove(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
    bytes -= _sizes.remove(path) ?? 0;
  }

  Future<void> _trim({int extra = 0, int count = 0}) async {
    while (_sizes.isNotEmpty &&
        (bytes + extra > limit || _sizes.length + count > capacity)) {
      await _remove(_sizes.keys.first);
    }
  }

  // Accidental damage detection, not an authenticity check.
  static int _checksum(List<int> data) {
    var value = 0x811c9dc5;
    for (final b in data) {
      value = ((value ^ b) * 16777619).toUnsigned(32);
    }
    return value;
  }

  Future<Entry?> read(String key) => _serial(() async {
        await _open();
        final path = _path(key);
        if (!_sizes.containsKey(path)) return null;
        try {
          final file = File(path);
          if (await file.length() > maxEntry) throw const FormatException();
          final bytes = await file.readAsBytes();
          final view = ByteData.sublistView(bytes);
          final cut = view.getUint32(4);
          if (view.getUint32(0) != _checksum(Uint8List.sublistView(bytes, 4))) {
            throw const FormatException();
          }
          final meta = jsonDecode(utf8.decode(bytes.sublist(8, cut)));
          if (meta['key'] != key || cut >= bytes.length) {
            throw const FormatException();
          }
          final hit = (
            until: DateTime.parse(meta['until'] as String),
            response: http.Response.bytes(
                Uint8List.sublistView(bytes, cut), 200,
                headers: Map<String, String>.from(meta['headers'] as Map))
          );
          _sizes[path] = _sizes.remove(path)!;
          return hit;
        } catch (_) {
          await _remove(path);
          return null;
        }
      });

  Future<void> write(String key, Entry? entry, int version) =>
      _serial(() async {
        if (version != generation) return;
        await _open();
        final path = _path(key);
        if (_sizes.containsKey(path)) await _remove(path);
        if (entry == null) return;
        final data = entry.response.bodyBytes;
        final header = utf8.encode(jsonEncode({
          'key': key,
          'until': entry.until.toUtc().toIso8601String(),
          'headers': entry.response.headers
        }));
        final cut = 8 + header.length, size = cut + data.length;
        if (size > limit || size > maxEntry || capacity < 1) return;
        final raw = Uint8List(size)
          ..setAll(8, header)
          ..setAll(cut, data);
        final view = ByteData.sublistView(raw)..setUint32(4, cut);
        view.setUint32(0, _checksum(Uint8List.sublistView(raw, 4)));
        await _trim(extra: size, count: 1);
        _sizes[path] = size;
        bytes += size;
        try {
          await File(path).writeAsBytes(raw);
        } catch (_) {
          await _remove(path);
          rethrow;
        }
      });

  Future<void> clear() {
    generation++;
    pending.clear();
    _memory.clear();
    return _serial(() async {
      await _open();
      for (final path in _sizes.keys.toList()) {
        await _remove(path);
      }
    });
  }
}
