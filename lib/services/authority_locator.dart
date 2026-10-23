import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:latlong2/latlong.dart';

import '../models/user_role.dart';
import '../l10n/l10n.dart';

/// কীভাবে authority ঠিক হলো (UI-তে দেখাতে)।
enum AuthorityMethod { boundary, address, fallback }

class AuthorityMatch {
  final MunicipalityAuthority authority;
  final AuthorityMethod method;
  const AuthorityMatch(this.authority, this.method);

  String get explanation => switch (method) {
        AuthorityMethod.boundary => tr.authAuto,
        AuthorityMethod.address => tr.authFromAddress,
        AuthorityMethod.fallback => tr.authOutside,
      };
}

/// একটি পলিগন: বাইরের রিং ও ভেতরের ফাঁকা অংশ (holes); বিন্দু = (lng, lat)।
class _Polygon {
  final List<List<Point<double>>> rings;
  _Polygon(this.rings);

  bool contains(Point<double> p) {
    if (!_inRing(rings.first, p)) return false;
    for (final hole in rings.skip(1)) {
      if (_inRing(hole, p)) return false;
    }
    return true;
  }

  static bool _inRing(List<Point<double>> ring, Point<double> p) {
    var inside = false;
    for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      final a = ring[i], b = ring[j];
      if ((a.y > p.y) != (b.y > p.y) &&
          p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
        inside = !inside;
      }
    }
    return inside;
  }

  /// রিং-এর কিনারা থেকে দূরত্ব (ডিগ্রি; শুধু তুলনার জন্য)।
  double distanceTo(Point<double> p) {
    var best = double.infinity;
    for (final ring in rings) {
      for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
        best = min(best, _segDist(p, ring[j], ring[i]));
      }
    }
    return best;
  }

  static double _segDist(Point<double> p, Point<double> a, Point<double> b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0
        ? 0.0
        : (((p.x - a.x) * dx + (p.y - a.y) * dy) / len2).clamp(0.0, 1.0);
    final cx = a.x + t * dx, cy = a.y + t * dy;
    return sqrt((p.x - cx) * (p.x - cx) + (p.y - cy) * (p.y - cy));
  }
}

/// বান্ডেল করা সরলীকৃত সীমানা (assets/boundaries/city_corporations.geojson) দিয়ে অফলাইনে
/// GPS → city corporation। প্রতিটি feature-এর properties.authority = dncc | dscc | ccc।
class AuthorityLocator {
  final Map<MunicipalityAuthority, List<_Polygon>> _polygons;
  AuthorityLocator._(this._polygons);

  static const asset = 'assets/boundaries/city_corporations.geojson';

  static Future<AuthorityLocator> loadAsset() async =>
      AuthorityLocator.fromGeoJson(await rootBundle.loadString(asset));

  factory AuthorityLocator.fromGeoJson(String geojson) {
    final data = jsonDecode(geojson) as Map<String, dynamic>;
    final out = <MunicipalityAuthority, List<_Polygon>>{};
    for (final f in data['features'] as List) {
      final props = (f['properties'] as Map?) ?? const {};
      final authority = MunicipalityAuthority.values
          .where((a) => a.name == props['authority'])
          .firstOrNull;
      if (authority == null) continue;
      final geom = f['geometry'] as Map;
      final coords = geom['coordinates'] as List;
      final polys = geom['type'] == 'MultiPolygon' ? coords : [coords];
      for (final poly in polys) {
        out.putIfAbsent(authority, () => []).add(_Polygon([
              for (final ring in poly as List)
                [
                  for (final c in ring as List)
                    Point((c[0] as num).toDouble(), (c[1] as num).toDouble())
                ]
            ]));
      }
    }
    return AuthorityLocator._(out);
  }

  Set<MunicipalityAuthority> get coveredAuthorities => _polygons.keys.toSet();

  /// প্রথমে সীমানার ভেতরে কি না; না হলে ঠিকানার শহরের নাম; না হলে RHD।
  AuthorityMatch locate(LatLng point, {String? cityName}) {
    final p = Point(point.longitude, point.latitude);
    for (final entry in _polygons.entries) {
      if (entry.value.any((poly) => poly.contains(p))) {
        return AuthorityMatch(entry.key, AuthorityMethod.boundary);
      }
    }
    final city = (cityName ?? '').toLowerCase();
    if (city.contains('chattogram') ||
        city.contains('chittagong') ||
        city.contains('চট্টগ্রাম')) {
      return const AuthorityMatch(
          MunicipalityAuthority.ccc, AuthorityMethod.address);
    }
    if (city.contains('dhaka') || city.contains('ঢাকা')) {
      // সীমানার একটু বাইরে, কিন্তু ঠিকানা ঢাকা: কাছের সিটি কর্পোরেশন
      final candidates = [
        MunicipalityAuthority.dncc,
        MunicipalityAuthority.dscc
      ].where(_polygons.containsKey).toList();
      if (candidates.isNotEmpty) {
        double dist(MunicipalityAuthority a) =>
            _polygons[a]!.map((poly) => poly.distanceTo(p)).reduce(min);
        candidates.sort((a, b) => dist(a).compareTo(dist(b)));
        return AuthorityMatch(candidates.first, AuthorityMethod.address);
      }
    }
    return const AuthorityMatch(
        MunicipalityAuthority.rhd, AuthorityMethod.fallback);
  }
}

/// অ্যাপ-জুড়ে একটি locator; main() চালুর সময় লোড হয়।
AuthorityLocator? authorityLocator;
