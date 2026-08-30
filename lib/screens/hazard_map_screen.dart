import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import '../models/hazard_model.dart';

class HazardMapScreen extends StatefulWidget {
  const HazardMapScreen({super.key});

  @override
  State<HazardMapScreen> createState() => _HazardMapScreenState();
}

class _HazardMapScreenState extends State<HazardMapScreen> {
  final MapController _mapController = MapController();

  final TextEditingController _startController =
      TextEditingController(text: "Dhaka, Bangladesh");
  final TextEditingController _destController =
      TextEditingController(text: "Chittagong, Bangladesh");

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
    _fetchLiveRouteFromCloud(_startPoint, _destPoint);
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
  void _calculateLiveHazards(List<LatLng> points, double distKm, int durMin) {
    int detected = 0;

    for (var hazard in dummyHazards) {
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
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("100% Dynamic Cloud Navigation",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E293B),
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
                  _destController.text =
                      "GPS (${latLng.latitude.toStringAsFixed(3)}, ${latLng.longitude.toStringAsFixed(3)})";
                  _cloudSuggestions = [];
                });
                _fetchLiveRouteFromCloud(_startPoint, latLng);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.roadhazard.app',
              ),

              // 🛣️ REAL DYNAMIC BLUE POLYLINE
              if (_dynamicRoute.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                        points: _dynamicRoute,
                        strokeWidth: 8.0,
                        color: Colors.blue.shade900.withOpacity(0.5)),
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
                      child: const Icon(Icons.trip_origin,
                          color: Colors.greenAccent, size: 30)),
                  Marker(
                      point: _destPoint,
                      width: 45,
                      height: 45,
                      child: const Icon(Icons.location_on,
                          color: Colors.redAccent, size: 40)),
                  ...dummyHazards.map((h) => Marker(
                        point: LatLng(h.latitude, h.longitude),
                        width: 36,
                        height: 36,
                        child: Container(
                          decoration: BoxDecoration(
                            color: h.severity >= 4
                                ? Colors.redAccent
                                : Colors.orangeAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.warning,
                              color: Colors.white, size: 18),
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
                      color: const Color(0xFF1E293B).withOpacity(0.97),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(color: Colors.black54, blurRadius: 10)
                      ],
                      border:
                          Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Start Field
                        Row(
                          children: [
                            const Icon(Icons.radio_button_checked,
                                color: Colors.greenAccent, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _startController,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText:
                                      "Start Place (Live Global Search)...",
                                  hintStyle: TextStyle(color: Colors.white38),
                                ),
                                onChanged: (val) => _onSearchLive(val, true),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 10),

                        // Destination Field
                        Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: Colors.redAccent, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _destController,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText:
                                      "Destination (Live Global Search)...",
                                  hintStyle: TextStyle(color: Colors.white38),
                                ),
                                onChanged: (val) => _onSearchLive(val, false),
                              ),
                            ),
                            if (_isSearching || _isLoadingRoute)
                              const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.cyanAccent))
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
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(color: Colors.black87, blurRadius: 14)
                        ],
                        border: Border.all(
                            color: Colors.cyanAccent.withOpacity(0.5)),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _cloudSuggestions.length,
                        separatorBuilder: (ctx, i) =>
                            const Divider(color: Colors.white10, height: 1),
                        itemBuilder: (ctx, i) {
                          final item = _cloudSuggestions[i];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.public,
                                color: Colors.cyanAccent, size: 22),
                            title: Text(
                              item['title'],
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                            ),
                            subtitle: Text(
                              item['subtitle'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 11),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios,
                                color: Colors.white30, size: 12),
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
                color: const Color(0xFF1E293B).withOpacity(0.96),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: _safetyScore > 75
                        ? Colors.greenAccent.withOpacity(0.5)
                        : Colors.orangeAccent.withOpacity(0.6)),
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
                          const Icon(Icons.directions_car_filled,
                              color: Colors.cyanAccent),
                          const SizedBox(width: 8),
                          Text(
                            "$_routeDistanceKm km  •  $_routeDurationMin min",
                            style: const TextStyle(
                                color: Colors.white,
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
                              ? Colors.green.shade800
                              : Colors.amber.shade900,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          "🛡️ Safety: $_safetyScore%",
                          style: const TextStyle(
                              color: Colors.white,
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
                          ? Colors.red.shade900.withOpacity(0.3)
                          : Colors.green.shade900.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _hazardCountOnRoute > 0
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_outline,
                          color: _hazardCountOnRoute > 0
                              ? Colors.redAccent
                              : Colors.greenAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _hazardCountOnRoute > 0
                                ? "Caution: $_hazardCountOnRoute Hazard on this selected path!"
                                : "Safe Route: No critical road hazards reported ahead.",
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11),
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
