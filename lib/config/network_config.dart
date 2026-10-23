import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

import 'app_theme.dart';

/// ম্যাপ টাইল ও OpenStreetMap/OSRM ওয়েব API চালু কি না। widget টেস্টে বন্ধ থাকে
/// (test/flutter_test_config.dart), যাতে কোনো টেস্ট নেটওয়ার্কে না যায়।
class AppNetwork {
  static bool enabled = true;
}

/// OpenStreetMap বেস ম্যাপ; নেটওয়ার্ক বন্ধ থাকলে (টেস্টে) কিছু না।
/// গাঢ় থিমে একই OSM টাইল রঙ-ফিল্টারে গাঢ় করা (নতুন টাইল সার্ভার নয়)।
Widget osmTileLayer() => AppNetwork.enabled
    ? TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.roadhazard.app',
        tileBuilder: pal.isDark ? darkModeTileBuilder : null,
      )
    : const SizedBox.shrink();
