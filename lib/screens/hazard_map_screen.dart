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
      TextEditingController(text: "Dhanmondi 32");
  final TextEditingController _destController =
      TextEditingController(text: "Mirpur 10");

  LatLng _startPoint = const LatLng(23.7465, 90.3760); // Dhanmondi 32
  LatLng _destPoint = const LatLng(23.8070, 90.3685); // Mirpur 10

  List<LatLng> _dynamicRoute = [];
  bool _isLoading = false;
  bool _isSelectingStartOnMap =
      false; // ম্যাপে ট্যাপ করলে স্টার্ট হবে নাকি ডেস্টিনেশন

  double _routeDistanceKm = 6.8;
  int _routeDurationMin = 24;
  int _safetyScore = 72;
  int _hazardCountOnRoute = 3;

  @override
  void initState() {
    super.initState();
    _fetchLiveRoute(_startPoint, _destPoint);
  }

  // 🔍 যেকোনো জায়গার নাম থেকে LatLng বের করার ইন্টেলিজেন্ট জিওকোডার
  Future<LatLng?> _geocodeAddress(String query) async {
    final clean = query.trim().toLowerCase();

    // ১. পরিচিত স্থানগুলোর দ্রুত ক্যাশড কোঅর্ডিনেট
    if (clean.contains("dhanmondi")) return const LatLng(23.7465, 90.3760);
    if (clean.contains("farmgate") || clean.contains("rajabazar"))
      return const LatLng(23.7570, 90.3880);
    if (clean.contains("mirpur")) return const LatLng(23.8070, 90.3685);
    if (clean.contains("gulshan")) return const LatLng(23.7925, 90.4078);
    if (clean.contains("banani")) return const LatLng(23.7937, 90.4043);
    if (clean.contains("uttara")) return const LatLng(23.8759, 90.3795);
    if (clean.contains("mohakhali")) return const LatLng(23.7775, 90.3995);
    if (clean.contains("shahbagh")) return const LatLng(23.7380, 90.3955);
    if (clean.contains("motijheel")) return const LatLng(23.7330, 90.4170);

    // ২. অনলাইন লাইভ ওপেনস্ট্রিটম্যাপ সার্চ (যদি নতুন কোনো স্থান হয়)
    try {
      final url = Uri.parse(
          "https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent("$query, Dhaka, Bangladesh")}&format=json&limit=1");
      final res =
          await http.get(url, headers: {'User-Agent': 'RoadHazardApp/1.0'});
      if (res.statusCode == 200) {
        final List data = json.decode(res.body);
        if (data.isNotEmpty) {
          return LatLng(
              double.parse(data[0]['lat']), double.parse(data[0]['lon']));
        }
      }
    } catch (e) {
      debugPrint("Geocoding network error: $e");
    }
    return null;
  }

  // 🌐 লাইভ ওএসআরএম রুট ফেচ করার মেথড
  Future<void> _fetchLiveRoute(LatLng start, LatLng dest) async {
    setState(() {
      _isLoading = true;
      _startPoint = start;
      _destPoint = dest;
    });

    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${start.longitude},${start.latitude};${dest.longitude},${dest.latitude}'
      '?overview=full&geometries=geojson',
    );

    try {
      final response = await http.get(url).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && (data['routes'] as List).isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']['coordinates'] as List;

          final List<LatLng> points = geometry.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();

          final distKm = ((route['distance'] as num).toDouble()) / 1000;
          final durMin = (((route['duration'] as num).toDouble()) / 60).round();

          _applyRouteMetrics(points, distKm, durMin);
          return;
        }
      }
    } catch (e) {
      debugPrint("Live API failed, using fallback: $e");
    }

    // স্মার্ট অফলাইন ফলব্যাক
    _applyRouteMetrics([
      start,
      LatLng((start.latitude + dest.latitude) / 2 + 0.003,
          (start.longitude + dest.longitude) / 2 + 0.003),
      dest,
    ], 5.8, 20);
  }

  void _applyRouteMetrics(List<LatLng> points, double distKm, int durMin) {
    int detected = 0;
    for (var h in dummyHazards) {
      for (var pt in points) {
        if ((h.latitude - pt.latitude).abs() +
                (h.longitude - pt.longitude).abs() <
            0.007) {
          detected++;
          break;
        }
      }
    }

    int score = 100 - (detected * 12);
    if (score < 35) score = 35;

    setState(() {
      _dynamicRoute = points;
      _routeDistanceKm = distKm;
      _routeDurationMin = durMin;
      _hazardCountOnRoute = detected;
      _safetyScore = score;
      _isLoading = false;
    });

    _mapController.move(
      LatLng((_startPoint.latitude + _destPoint.latitude) / 2,
          (_startPoint.longitude + _destPoint.longitude) / 2),
      12.6,
    );
  }

  // 🔘 "APPLY" চাপলে Start ও Dest দুটোকেই প্রসেস করা
  Future<void> _handleApply() async {
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    LatLng? newStart = await _geocodeAddress(_startController.text);
    LatLng? newDest = await _geocodeAddress(_destController.text);

    _startPoint = newStart ?? _startPoint;
    _destPoint = newDest ?? _destPoint;

    await _fetchLiveRoute(_startPoint, _destPoint);
  }

  // 🔄 Start & Destination অদল-বদল করার মেথড (Swap)
  void _swapLocations() {
    final tempText = _startController.text;
    _startController.text = _destController.text;
    _destController.text = tempText;

    final tempPoint = _startPoint;
    _startPoint = _destPoint;
    _destPoint = tempPoint;

    _fetchLiveRoute(_startPoint, _destPoint);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("Hazard-Aware Smart Navigation",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E293B),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location, color: Colors.cyanAccent),
            onPressed: () => _mapController.move(_startPoint, 14.0),
          )
        ],
      ),
      body: Stack(
        children: [
          // 🗺️ MAP
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: const LatLng(23.7750, 90.3800),
              initialZoom: 12.6,
              onTap: (tapPosition, latLng) {
                if (_isSelectingStartOnMap) {
                  _startController.text =
                      "Pinned Start (${latLng.latitude.toStringAsFixed(3)}, ${latLng.longitude.toStringAsFixed(3)})";
                  _fetchLiveRoute(latLng, _destPoint);
                } else {
                  _destController.text =
                      "Pinned Dest (${latLng.latitude.toStringAsFixed(3)}, ${latLng.longitude.toStringAsFixed(3)})";
                  _fetchLiveRoute(_startPoint, latLng);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.roadhazard.app',
              ),

              // 🛣️ BLUE ROUTE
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

              // 📍 START, DEST & HAZARDS
              MarkerLayer(
                markers: [
                  // 🟢 Start Marker
                  Marker(
                      point: _startPoint,
                      width: 42,
                      height: 42,
                      child: const Icon(Icons.trip_origin,
                          color: Colors.greenAccent, size: 30)),
                  // 🔴 Destination Marker
                  Marker(
                      point: _destPoint,
                      width: 45,
                      height: 45,
                      child: const Icon(Icons.location_on,
                          color: Colors.redAccent, size: 40)),
                  // ⚠️ Hazard Markers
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
                              border:
                                  Border.all(color: Colors.white, width: 2)),
                          child: const Icon(Icons.warning,
                              color: Colors.white, size: 18),
                        ),
                      )),
                ],
              ),
            ],
          ),

          // 🔍 TOP SEARCH, SWAP & APPLY CARD
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withOpacity(0.96),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 10)
                  ],
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Start Point Row
                    Row(
                      children: [
                        const Icon(Icons.radio_button_checked,
                            color: Colors.greenAccent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _startController,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 13),
                            decoration: const InputDecoration(
                                isDense: true,
                                border: InputBorder.none,
                                hintText: "Start (e.g. Dhanmondi, Farmgate)"),
                          ),
                        ),
                        // 🔄 Swap Button
                        IconButton(
                          icon: const Icon(Icons.swap_vert,
                              color: Colors.cyanAccent, size: 22),
                          onPressed: _swapLocations,
                          tooltip: "Swap Start & Destination",
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white12, height: 6),

                    // Destination Point Row
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            color: Colors.redAccent, size: 18),
                        const SizedBox(width: 8),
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
                                hintText: "Destination (e.g. Mirpur, Uttara)"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 🎯 Map Tap Selector Mode (Start নাকি Destination)
                    Row(
                      children: [
                        const Text("Map Click sets: ",
                            style:
                                TextStyle(color: Colors.white60, fontSize: 11)),
                        ChoiceChip(
                          label: const Text("🟢 Start",
                              style: TextStyle(fontSize: 10)),
                          selected: _isSelectingStartOnMap,
                          selectedColor: Colors.green.shade800,
                          onSelected: (v) =>
                              setState(() => _isSelectingStartOnMap = true),
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: const Text("🔴 Destination",
                              style: TextStyle(fontSize: 10)),
                          selected: !_isSelectingStartOnMap,
                          selectedColor: Colors.red.shade800,
                          onSelected: (v) =>
                              setState(() => _isSelectingStartOnMap = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 🔘 BIG "APPLY & CALCULATE ROUTE" BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 42,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _handleApply,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.black))
                            : const Icon(Icons.alt_route, size: 18),
                        label: Text(
                          _isLoading
                              ? "CALCULATING ROUTE & HAZARDS..."
                              : "APPLY & CALCULATE ROUTE",
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.cyanAccent,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 🛡️ BOTTOM REAL-TIME SAFETY BAR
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
                            "${_routeDistanceKm.toStringAsFixed(1)} km  •  $_routeDurationMin min",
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
                                ? "Caution: $_hazardCountOnRoute Hazards on this selected path!"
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
