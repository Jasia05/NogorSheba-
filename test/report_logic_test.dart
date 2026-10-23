import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/services/address_service.dart';
import 'package:flutter_application_1/services/authority_locator.dart';
import 'package:flutter_application_1/services/detector_worker.dart';
import 'package:flutter_application_1/services/report_assessment.dart';
import 'package:flutter_application_1/services/severity.dart';

Recognition rec(String label, double score,
        {double x = .3, double y = .3, double w = .2, double h = .2}) =>
    Recognition(label: label, score: score, x: x, y: y, w: w, h: h);

void main() {
  group('Authority from GPS (bundled OCHA/BBS boundaries)', () {
    final locator = AuthorityLocator.fromGeoJson(
        File('assets/boundaries/city_corporations.geojson').readAsStringSync());

    test('boundaries cover DNCC, DSCC and Chattogram', () {
      expect(locator.coveredAuthorities, {
        MunicipalityAuthority.dncc,
        MunicipalityAuthority.dscc,
        MunicipalityAuthority.ccc,
      });
    });

    test('known DNCC points', () {
      for (final p in const [
        LatLng(23.7944, 90.4143), // Gulshan 2
        LatLng(23.8740, 90.3970), // Uttara Sector 7
        LatLng(23.8069, 90.3687), // Mirpur 10
      ]) {
        final m = locator.locate(p);
        expect(m.authority, MunicipalityAuthority.dncc, reason: '$p');
        expect(m.method, AuthorityMethod.boundary);
      }
    });

    test('known DSCC points', () {
      for (final p in const [
        LatLng(23.7330, 90.4172), // Motijheel
        LatLng(23.7189, 90.3881), // Lalbagh Fort
        LatLng(23.7561, 90.3740), // Dhanmondi 27
      ]) {
        expect(locator.locate(p).authority, MunicipalityAuthority.dscc,
            reason: '$p');
      }
    });

    test('Chattogram point', () {
      expect(locator.locate(const LatLng(22.3270, 91.8120)).authority,
          MunicipalityAuthority.ccc); // Agrabad
    });

    test('point outside all city corporations → RHD fallback', () {
      for (final p in const [
        LatLng(23.8450, 90.2600), // Savar
        LatLng(24.0000, 90.4200), // Gazipur
      ]) {
        final m = locator.locate(p);
        expect(m.authority, MunicipalityAuthority.rhd, reason: '$p');
        expect(m.method, AuthorityMethod.fallback);
      }
    });

    test('outside the polygons but the address says Chattogram or Dhaka', () {
      final ctg =
          locator.locate(const LatLng(22.40, 91.90), cityName: 'Chattogram');
      expect([ctg.authority, ctg.method],
          [MunicipalityAuthority.ccc, AuthorityMethod.address]);
      // Just east of the DSCC boundary (outside all polygons) with a Dhaka address
      final dhaka =
          locator.locate(const LatLng(23.72, 90.52), cityName: 'Dhaka');
      expect(dhaka.method, AuthorityMethod.address);
      expect(dhaka.authority,
          isIn([MunicipalityAuthority.dncc, MunicipalityAuthority.dscc]));
    });
  });

  group('AI decides type and severity', () {
    test('no detection → no category', () {
      expect(assessPhotoDetections(const []), isNull);
    });

    test('only unknown labels → no category', () {
      expect(assessPhotoDetections([rec('Cat', 0.9)]), isNull);
    });

    test('several detections → the most severe one is the main type', () {
      final a = assessPhotoDetections([
        rec('Road_Crack', 0.95, y: .1, h: .1), // severity 2
        rec('Open_Manhole', 0.55, y: .5, h: .4), // severity 5
        rec('Severe_Pothole', 0.80, y: .5, h: .3),
      ])!;
      expect(a.type, HazardType.openManhole);
      expect(a.confidence, 0.55);
      expect(a.severity.severity, 5);
      expect(a.all.length, 3);
    });

    test('equal severity → higher confidence wins', () {
      final a = assessPhotoDetections([
        rec('Severe_Pothole', 0.62),
        rec('Severe_Pothole', 0.81),
      ])!;
      expect(a.confidence, 0.81);
    });

    test('severity explanation and unrated unknown type', () {
      final s = assessSeverity(HazardType.openManhole,
          box: const Rect.fromLTRB(.2, .55, .8, 1.0));
      expect(s.severity, 5);
      expect(s.explanation, contains('Open Manhole'));
      expect(s.explanation, contains('close to the camera'));
      expect(severityLevelName(s.severity), 'Critical');
      final u = assessSeverity(HazardType.unknown);
      expect([u.severity, severityLevelName(0)], [0, 'Unrated']);
    });
  });

  test('address formatting drops empty and repeated parts', () {
    expect(
        formatAddress(
            road: 'Road 11', area: 'Banani', thana: 'Gulshan', city: 'Dhaka'),
        'Road 11, Banani, Gulshan, Dhaka');
    expect(formatAddress(road: '', area: 'Dhaka', thana: null, city: 'Dhaka'),
        'Dhaka');
  });
}
