import 'package:flutter/widgets.dart';
import '../features/offline/widgets/public_tiles.dart';

/// Existing app network gate. Tests switch this off before creating widgets.
class AppNetwork {
  static final setting = ValueNotifier(true);
  static bool get enabled => setting.value;
  static set enabled(bool value) => setting.value = value;
}

Widget osmTileLayer() => const PublicTiles();
