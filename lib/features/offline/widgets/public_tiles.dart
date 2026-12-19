import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import '../../../config/network_config.dart';
import '../../../config/app_theme.dart';
import '../../../services/sync_service.dart';
import '../../../l10n/l10n.dart';
import '../services/tile_http.dart';

bool get _online => AppNetwork.enabled && (syncService?.isOnline ?? true);

class PublicTiles extends StatelessWidget {
  const PublicTiles({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([AppNetwork.setting, syncService]),
      builder: (_, child) =>
          _online ? const _InteractiveLayer() : const _Missing());
}

class _Missing extends StatelessWidget {
  const _Missing();
  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: Align(
          alignment: Alignment.topLeft,
          child: ColoredBox(
              color: pal.surface,
              child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(context.l10n.offMap,
                      style: TextStyle(color: pal.text, fontSize: 12))))));
}

class _InteractiveLayer extends StatefulWidget {
  const _InteractiveLayer();
  @override
  State<_InteractiveLayer> createState() => _LayerState();
}

class _LayerState extends State<_InteractiveLayer> {
  bool incomplete = false;
  late final _provider = _Provider(() {
    if (mounted && !incomplete) setState(() => incomplete = true);
  });
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'bd.nogorsheba.app',
            panBuffer: 0,
            maxNativeZoom: 19,
            tileProvider: _provider,
            tileBuilder: pal.isDark ? darkModeTileBuilder : null),
        if (incomplete) const _Missing(),
      ]);
}

class _Provider extends TileProvider {
  final VoidCallback missing;
  _Provider(this.missing);
  final client = TileHttp(http.Client(), connected: () => _online);
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      _Image(client, Uri.parse(getTileUrl(coordinates, options)), missing);
  @override
  void dispose() {
    client.close();
    super.dispose();
  }
}

// Do not let Flutter's decoded image cache bypass HTTP expiry or no-store.
class _Image extends ImageProvider<_Image> {
  final TileHttp client;
  final Uri url;
  final VoidCallback missing;
  const _Image(this.client, this.url, this.missing);
  @override
  Future<_Image> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);
  @override
  ImageStreamCompleter loadImage(_Image key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);
  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final data = await client.readBytes(url);
      try {
        return await decode(await ui.ImmutableBuffer.fromUint8List(data));
      } catch (_) {
        await client.discard(url);
        rethrow;
      }
    } catch (_) {
      missing();
      return decode(await ui.ImmutableBuffer.fromUint8List(
          TileProvider.transparentImage));
    } finally {
      scheduleMicrotask(() =>
          PaintingBinding.instance.imageCache.evict(this, includeLive: false));
    }
  }
}
