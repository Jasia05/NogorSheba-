import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';

import '../config/app_constants.dart';

class ResolvedAddress {
  /// পড়ার মতো ঠিকানা: রাস্তা, এলাকা, থানা, শহর।
  final String address;

  /// শহরের নাম (authority fallback-এর জন্য), যেমন "Dhaka" বা "Chattogram"।
  final String? city;
  const ResolvedAddress(this.address, this.city);
}

/// Placemark → "রাস্তা, এলাকা, থানা, শহর" (ফাঁকা/পুনরাবৃত্ত অংশ বাদ)।
String formatAddress({
  String? road,
  String? area,
  String? thana,
  String? city,
}) {
  final parts = <String>[];
  for (final p in [road, area, thana, city]) {
    final v = p?.trim();
    if (v == null || v.isEmpty) continue;
    if (parts.any((x) => x.toLowerCase() == v.toLowerCase())) continue;
    parts.add(v);
  }
  return parts.join(', ');
}

/// ফোনের নিজস্ব geocoder (iOS CLGeocoder / Android Geocoder) দিয়ে reverse-geocode।
/// ইন্টারনেট লাগে; অফলাইনে null ফেরত দেয় (রিপোর্ট সেভ হয়, ঠিকানা পরে sync-এ)।
/// একসাথে একটাই অনুরোধ, এবং অনুরোধের মাঝে ন্যূনতম kGeocodeMinInterval বিরতি।
class AddressService {
  AddressService._();
  static final AddressService instance = AddressService._();

  final Geocoding _geocoding = Geocoding();
  Future<void> _queue = Future.value();
  DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  Future<ResolvedAddress?> reverseGeocode(double lat, double lng) {
    final completer = Completer<ResolvedAddress?>();
    _queue = _queue.then((_) async {
      final wait = kGeocodeMinInterval - DateTime.now().difference(_last);
      if (!wait.isNegative) await Future.delayed(wait);
      _last = DateTime.now();
      try {
        final marks = await _geocoding
            .placemarkFromCoordinates(lat, lng)
            .timeout(kGeocodeTimeout);
        if (marks.isEmpty) return completer.complete(null);
        final m = marks.first;
        final text = formatAddress(
          road:
              (m.thoroughfare?.isNotEmpty ?? false) ? m.thoroughfare : m.street,
          area: m.subLocality,
          thana: m.subAdministrativeArea,
          city: m.locality ?? m.administrativeArea,
        );
        completer.complete(text.isEmpty
            ? null
            : ResolvedAddress(text, m.locality ?? m.administrativeArea));
      } catch (e) {
        debugPrint("Reverse geocoding unavailable: $e");
        completer.complete(null);
      }
    });
    return completer.future;
  }
}
