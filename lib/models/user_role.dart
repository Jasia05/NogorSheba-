import 'package:latlong2/latlong.dart';

import '../services/authority_locator.dart';
import '../l10n/l10n.dart';

enum UserRole { citizen, municipality }

enum MunicipalityAuthority { dncc, dscc, ccc, rhd }

extension MunicipalityAuthorityInfo on MunicipalityAuthority {
  String get fullName {
    switch (this) {
      case MunicipalityAuthority.dncc:
        return tr.authorityDncc;
      case MunicipalityAuthority.dscc:
        return tr.authorityDscc;
      case MunicipalityAuthority.ccc:
        return tr.authorityCcc;
      case MunicipalityAuthority.rhd:
        return tr.authorityRhd;
    }
  }

  String get shortName => name.toUpperCase();

  LatLng get center {
    switch (this) {
      case MunicipalityAuthority.dncc:
        return const LatLng(23.8103, 90.4125);
      case MunicipalityAuthority.dscc:
        return const LatLng(23.7280, 90.4100);
      case MunicipalityAuthority.ccc:
        return const LatLng(22.3569, 91.7832);
      case MunicipalityAuthority.rhd:
        return const LatLng(23.3000, 90.9000);
    }
  }

  double get defaultZoom => this == MunicipalityAuthority.rhd ? 7.5 : 12.5;

  // আনুমানিক সীমানা (Demo-grade approximate jurisdiction boundary)
  List<LatLng> get boundary {
    switch (this) {
      case MunicipalityAuthority.dncc:
        return const [
          LatLng(23.900, 90.340),
          LatLng(23.900, 90.470),
          LatLng(23.760, 90.480),
          LatLng(23.755, 90.345),
        ];
      case MunicipalityAuthority.dscc:
        return const [
          LatLng(23.755, 90.345),
          LatLng(23.760, 90.480),
          LatLng(23.680, 90.470),
          LatLng(23.690, 90.360),
        ];
      case MunicipalityAuthority.ccc:
        return const [
          LatLng(22.430, 91.760),
          LatLng(22.420, 91.880),
          LatLng(22.270, 91.850),
          LatLng(22.290, 91.740),
        ];
      case MunicipalityAuthority.rhd:
        return const [];
    }
  }
}

/// GPS অবস্থান কোন city corporation-এর সীমানায় পড়ে।
/// বান্ডেল করা আসল সীমানা লোড হয়ে থাকলে সেটা ব্যবহার (services/authority_locator.dart),
/// না হলে নিচের আনুমানিক আয়তক্ষেত্র। কোনো শহরের সীমানায় না পড়লে হাইওয়ে ধরে RHD।
MunicipalityAuthority authorityForLocation(LatLng point) {
  final locator = authorityLocator;
  if (locator != null) return locator.locate(point).authority;
  for (final authority in MunicipalityAuthority.values) {
    final polygon = authority.boundary;
    if (polygon.length >= 3 && _containsPoint(polygon, point)) return authority;
  }
  return MunicipalityAuthority.rhd;
}

bool _containsPoint(List<LatLng> polygon, LatLng p) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i], b = polygon[j];
    if ((a.latitude > p.latitude) != (b.latitude > p.latitude) &&
        p.longitude <
            (b.longitude - a.longitude) *
                    (p.latitude - a.latitude) /
                    (b.latitude - a.latitude) +
                a.longitude) {
      inside = !inside;
    }
  }
  return inside;
}

class AppUser {
  final String id;
  final String displayName;
  final UserRole role;
  final MunicipalityAuthority?
      authority; // শুধুমাত্র municipality officer-এর জন্য

  /// অ্যাকাউন্ট কবে খোলা (Firebase); জানা না থাকলে null।
  final DateTime? createdAt;

  const AppUser({
    required this.id,
    required this.displayName,
    required this.role,
    this.authority,
    this.createdAt,
  });

  bool get isOfficer => role == UserRole.municipality;
}
