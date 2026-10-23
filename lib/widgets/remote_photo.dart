import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_constants.dart';
import '../services/sync_service.dart';
import '../config/app_theme.dart';

/// সার্ভারের ছবি: "fsphoto:" (Firestore blob) অথবা পুরোনো http URL।
/// Firestore-এর ছবি একবার নামিয়ে ফোনের cache-এ রাখা হয় (বারবার read খরচ নয়)।
class RemotePhotoCache {
  static final Map<String, Future<Uint8List?>> _memory = {};

  static Future<Uint8List?> load(String url) => _memory.putIfAbsent(
      url,
      () => _load(url).then((bytes) {
            // ব্যর্থ হলে পরের বার আবার চেষ্টা
            if (bytes == null) _memory.remove(url);
            return bytes;
          }, onError: (Object e) {
            _memory.remove(url);
            debugPrint("Photo download failed ($url): $e");
            return null;
          }));

  static Future<Uint8List?> _load(String url) async {
    final name = url.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final dir =
        Directory('${(await getTemporaryDirectory()).path}/photo_cache');
    final file = File('${dir.path}/$name.jpg');
    if (await file.exists()) return file.readAsBytes();
    final bytes = await syncService?.downloadPhoto(url);
    if (bytes != null) {
      await dir.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    }
    return bytes;
  }
}

/// [url]-এর ছবি; লোড না হলে [error] (বা ফাঁকা)।
class RemotePhoto extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final Widget? error;
  const RemotePhoto(this.url, {super.key, this.fit = BoxFit.cover, this.error});

  @override
  Widget build(BuildContext context) {
    final fallback = error ?? ColoredBox(color: pal.surface);
    if (!url.startsWith(kFirestorePhotoScheme)) {
      return Image.network(url,
          fit: fit, errorBuilder: (_, __, ___) => fallback);
    }
    return FutureBuilder<Uint8List?>(
      future: RemotePhotoCache.load(url),
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes != null) return Image.memory(bytes, fit: fit);
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
              child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2)));
        }
        return fallback;
      },
    );
  }
}
