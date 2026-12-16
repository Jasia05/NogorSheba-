import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import '../state/hazard_store.dart';
import '../features/gis/screens/hazard_intelligence_screen.dart';
import 'report_details_screen.dart';
import '../config/network_config.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

class HazardMapScreen extends StatefulWidget {
  const HazardMapScreen({super.key});

  @override
  State<HazardMapScreen> createState() => _HazardMapScreenState();
}

class _HazardMapScreenState extends State<HazardMapScreen> {
  final MapController _mapController = MapController();

  final TextEditingController _startController =
      TextEditingController(text: tr.mapDefaultStart);
  final TextEditingController _destController =
      TextEditingController(text: tr.mapDefaultDest);

  LatLng _startPoint = const LatLng(23.8103, 90.4125); // Default Center (Dhaka)
  LatLng _destPoint =
      const LatLng(22.3569, 91.7832); // Default Destination (Chittagong)

  List<Map<String, dynamic>> _cloudSuggestions = [];
  bool _isSearchingStart = false;
  bool _isSearching = false;
  Timer? _debounceTimer;

  List<LatLng> _dynamicRoute = [];
  bool _isLoadingRoute = false;
  double _routeDistanceKm = 0.0;
  int _routeDurationMin = 0;
  int _safetyScore = 100;
  int _hazardCountOnRoute = 0;

  @override
  void initState() {
    super.initState();
    hazardStore.addListener(_onHazardsChanged);
    _fetchLiveRouteFromCloud(_startPoint, _destPoint);
  }

  @override
  void dispose() {
    hazardStore.removeListener(_onHazardsChanged);
    _debounceTimer?.cancel();
    _startController.dispose();
    _destController.dispose();
    super.dispose();
  }

  // Officer কোনো হ্যাজার্ড Repaired করলে ম্যাপ পিন ও রুট সেফটি স্কোর রিফ্রেশ
  void _onHazardsChanged() {
    if (!mounted) return;
    if (_dynamicRoute.isNotEmpty) {
      _calculateLiveHazards(_dynamicRoute, _routeDistanceKm, _routeDurationMin,
          recenter: false);
    } else {
      setState(() {});
    }
  }

  // 🌐 ১০০% পিওর লাইভ ক্লাউড সার্চ (কোনো স্ট্যাটিক ডেটা নেই - সম্পূর্ণ ওপেনস্ট্রিটম্যাপ লাইভ এপিআই)
  void _onSearchLive(String query, bool isStart) {
    _debounceTimer?.cancel();
    final clean = query.trim();

    if (clean.length < 2) {
      setState(() {
        _cloudSuggestions = [];
        _isSearching = false;
      });
      return;
    }

    if (!AppNetwork.enabled) return;
    _debounceTimer = Timer(const Duration(milliseconds: 400), () async {
      setState(() {
        _isSearchingStart = isStart;
        _isSearching = true;
      });

      // সরাসরি ওপেনস্ট্রিটম্যাপ লাইভ সার্ভারে রিকোয়েস্ট
      final url = Uri.parse(
        "https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(clean)}&format=json&limit=6&addressdetails=1",
      );

      try {
        final res = await http.get(url, headers: {
          'User-Agent': 'RoadHazardDetector_App_EdgeAI/1.0',
        }).timeout(const Duration(seconds: 4));

        if (res.statusCode == 200) {
          final List data = json.decode(res.body);
          final List<Map<String, dynamic>> results = [];

          for (var item in data) {
            results.add({
              'title': item['display_name'].toString().split(',')[0].trim(),
              'subtitle': item['display_name'].toString(),
              'lat': double.parse(item['lat']),
              'lon': double.parse(item['lon']),
            });
          }

          if (mounted) {
            setState(() {
              _cloudSuggestions = results;
              _isSearching = false;
            });
          }
        }
      } catch (e) {
        debugPrint("Live Geocoding Network Error: $e");
        if (mounted) setState(() => _isSearching = false);
      }
    });
  }

  // ড্রপডাউন থেকে প্লেস সিলেক্ট করা
  void _selectPlace(Map<String, dynamic> place) {
    final lat = place['lat'] as double;
    final lon = place['lon'] as double;
    final title = place['title'] as String;

    setState(() {
      if (_isSearchingStart) {
        _startPoint = LatLng(lat, lon);
        _startController.text = title;
      } else {
        _destPoint = LatLng(lat, lon);
        _destController.text = title;
      }
      _cloudSuggestions = [];
      _isSearching = false;
    });

    FocusScope.of(context).unfocus();
    _fetchLiveRouteFromCloud(_startPoint, _destPoint);
  }

  // 🛣️ ১০০% পিওর লাইভ ওএসআরএম স্যাটেলাইট রাউটিং ইঞ্জিন
  Future<void> _fetchLiveRouteFromCloud(LatLng start, LatLng dest) async {
    if (!AppNetwork.enabled) return;
    setState(() => _isLoadingRoute = true);

    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${start.longitude},${start.latitude};${dest.longitude},${dest.latitude}'
      '?overview=full&geometries=geojson',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']['coordinates'] as List;

          final List<LatLng> livePoints = geometry.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          final distKm = ((route['distance'] as num).toDouble()) / 1000;
          final durMin = (((route['duration'] as num).toDouble()) / 60).round();

          _calculateLiveHazards(livePoints, distKm, durMin);
          return;
        }
      }
    } catch (e) {
      debugPrint("Live OSRM Routing Error: $e");
    } finally {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  // 🛡️ লাইভ রুটের উপর অন-রোড হ্যাজার্ড বিশ্লেষণ
  void _calculateLiveHazards(List<LatLng> points, double distKm, int durMin,
      {bool recenter = true}) {
    int detected = 0;

    for (var hazard in hazardStore.activeHazards) {
      for (var pt in points) {
        if ((hazard.latitude - pt.latitude).abs() +
                (hazard.longitude - pt.longitude).abs() <
            0.007) {
          detected++;
          break;
        }
      }
    }

    int score = 100 - (detected * 12);
    if (score < 30) score = 30;

    if (mounted) {
      setState(() {
        _dynamicRoute = points;
        _routeDistanceKm = double.parse(distKm.toStringAsFixed(1));
        _routeDurationMin = durMin;
        _hazardCountOnRoute = detected;
        _safetyScore = score;
      });

      if (!recenter) return;
      _mapController.move(
        LatLng((_startPoint.latitude + _destPoint.latitude) / 2,
            (_startPoint.longitude + _destPoint.longitude) / 2),
        10.5,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: tr.gisTitle,
            icon: const Icon(Icons.layers_outlined),
            onPressed: () => HazardIntelligenceScreen.open(context),
          ),
        ],
        title: Text(tr.mapTitle,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: Stack(
        children: [
          // 🗺️ INTERACTIVE MAP
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _startPoint,
              initialZoom: 11.0,
              onTap: (pos, latLng) {
                setState(() {
                  _destPoint = latLng;
                  _destController.text = tr.mapGpsPoint(
                      latLng.latitude.toStringAsFixed(3),
                      latLng.longitude.toStringAsFixed(3));
                  _cloudSuggestions = [];
                });
                _fetchLiveRouteFromCloud(_startPoint, latLng);
              },
            ),
            children: [
              osmTileLayer(),

              // 🛣️ REAL DYNAMIC BLUE POLYLINE
              if (_dynamicRoute.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                        points: _dynamicRoute,
                        strokeWidth: 8.0,
                        color: Colors.blue.shade900.withValues(alpha: 0.5)),
                    Polyline(
                        points: _dynamicRoute,
                        strokeWidth: 5.0,
                        color: const Color(0xFF2563EB)),
                  ],
                ),

              // 📍 START, DESTINATION & HAZARD PINS
              MarkerLayer(
                markers: [
                  Marker(
                      point: _startPoint,
                      width: 42,
                      height: 42,
                      child: Icon(Icons.trip_origin,
                          color: pal.success, size: 30)),
                  Marker(
                      point: _destPoint,
                      width: 45,
                      height: 45,
                      child:
                          Icon(Icons.location_on, color: pal.danger, size: 40)),
                  ...hazardStore.activeHazards.map((h) => Marker(
                        point: LatLng(h.latitude, h.longitude),
                        width: 36,
                        height: 36,
                        child: GestureDetector(
                          onTap: () => ReportDetailsScreen.open(context, h.id),
                          child: Container(
                            decoration: BoxDecoration(
                              color: h.severity >= 4
                                  ? AppPalette.strongDanger
                                  : AppPalette.strongWarning,
                              shape: BoxShape.circle,
                              border: Border.all(color: pal.onStrong, width: 2),
                            ),
                            child: Icon(Icons.warning,
                                color: pal.onStrong, size: 18),
                          ),
                        ),
                      )),
                ],
              ),
            ],
          ),

          // 🔍 TOP SEARCH & AUTOCOMPLETE DROPDOWN
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: pal.surface.withValues(alpha: 0.97),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(color: Colors.black54, blurRadius: 10)
                      ],
                      border:
                          Border.all(color: pal.primary.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Start Field
                        Row(
                          children: [
                            Icon(Icons.radio_button_checked,
                                color: pal.success, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _startController,
                                style: TextStyle(color: pal.text, fontSize: 13),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: tr.mapStartHint,
                                  hintStyle: TextStyle(color: pal.textMuted),
                                ),
                                onChanged: (val) => _onSearchLive(val, true),
                              ),
                            ),
                          ],
                        ),
                        Divider(color: pal.outline, height: 10),

                        // Destination Field
                        Row(
                          children: [
                            Icon(Icons.location_on,
                                color: pal.danger, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _destController,
                                style: TextStyle(
                                    color: pal.text,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: tr.mapDestHint,
                                  hintStyle: TextStyle(color: pal.textMuted),
                                ),
                                onChanged: (val) => _onSearchLive(val, false),
                              ),
                            ),
                            if (_isSearching || _isLoadingRoute)
                              SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: pal.primary))
                          ],
                        ),
                      ],
                    ),
                  ),

                  // 📋 LIVE CLOUD AUTOCOMPLETE DROPDOWN
                  if (_cloudSuggestions.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      constraints: const BoxConstraints(maxHeight: 230),
                      decoration: BoxDecoration(
                        color: pal.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(color: Colors.black87, blurRadius: 14)
                        ],
                        border: Border.all(
                            color: pal.primary.withValues(alpha: 0.5)),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cloudSuggestions.length,
                        separatorBuilder: (ctx, i) =>
                            Divider(color: pal.outline, height: 1),
                        itemBuilder: (ctx, i) {
                          final item = _cloudSuggestions[i];
                          return ListTile(
                            dense: true,
                            leading: Icon(Icons.public,
                                color: pal.primary, size: 22),
                            title: Text(
                              item['title'],
                              style: TextStyle(
                                  color: pal.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                            ),
                            subtitle: Text(
                              item['subtitle'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  TextStyle(color: pal.textMuted, fontSize: 12),
                            ),
                            trailing: Icon(Icons.arrow_forward_ios,
                                color: pal.textMuted, size: 12),
                            onTap: () => _selectPlace(item),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),

          // 🛡️ BOTTOM REAL-TIME SAFETY & ROUTE SUMMARY
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: pal.surface.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: _safetyScore > 75
                        ? pal.success.withValues(alpha: 0.5)
                        : pal.warning.withValues(alpha: 0.6)),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, blurRadius: 12)
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.directions_car_filled, color: pal.primary),
                          const SizedBox(width: 8),
                          Text(
                            tr.mapRouteSummary(
                                _routeDistanceKm.toStringAsFixed(1),
                                num0(_routeDurationMin)),
                            style: TextStyle(
                                color: pal.text,
                                fontWeight: FontWeight.bold,
                                fontSize: 16),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _safetyScore > 75
                              ? AppPalette.strongSuccess
                              : AppPalette.strongWarning,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          tr.mapSafety(num0(_safetyScore)),
                          style: TextStyle(
                              color: pal.text,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _hazardCountOnRoute > 0
                          ? AppPalette.strongDanger.withValues(alpha: 0.3)
                          : AppPalette.strongSuccess.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _hazardCountOnRoute > 0
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_outline,
                          color: _hazardCountOnRoute > 0
                              ? pal.danger
                              : pal.success,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _hazardCountOnRoute > 0
                                ? tr.mapCaution(_hazardCountOnRoute,
                                    num0(_hazardCountOnRoute))
                                : tr.mapSafe,
                            style:
                                TextStyle(color: pal.textMuted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
