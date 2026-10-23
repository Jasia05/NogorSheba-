import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// লোকেশন সার্ভিস চালু ও পারমিশন আছে কি না দেখে; দরকার হলে পারমিশন চায়।
Future<bool> ensureLocationPermission() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  } catch (e) {
    debugPrint("Location permission error: $e");
    return false;
  }
}

/// একবার বর্তমান GPS অবস্থান; না পেলে null।
Future<Position?> currentPosition() async {
  if (!await ensureLocationPermission()) return null;
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
  } catch (e) {
    debugPrint("Location error: $e");
    return null;
  }
}
