import 'package:flutter/material.dart';
import '../models/hazard_model.dart';

class CitizenReportScreen extends StatefulWidget {
  const CitizenReportScreen({super.key});

  @override
  State<CitizenReportScreen> createState() => _CitizenReportScreenState();
}

class _CitizenReportScreenState extends State<CitizenReportScreen> {
  HazardType _selectedType = HazardType.severePothole;
  double _severity = 4.0;
  String _selectedAuthority = "Dhaka North City Corporation (DNCC)";
  final TextEditingController _descController = TextEditingController();

  bool _hasCapturedImage = true; // ডেমোর জন্য ডিফল্ট ট্রু রাখা হলো
  bool _isAIVerifying = false;
  bool _isSubmitting = false;

  void _submitReport() {
    setState(() => _isSubmitting = true);

    Future.delayed(const Duration(seconds: 2), () {
      final newReport = HazardReport(
        id: "CITIZEN-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}",
        type: _selectedType,
        severity: _severity.toInt(),
        confidence: 0.94,
        latitude: 23.8103,
        longitude: 90.4125,
        timestamp: DateTime.now(),
        isSynced: false, // অফলাইনে প্রথমে সেভ হবে
      );

      dummyHazards.insert(0, newReport);

      setState(() => _isSubmitting = false);

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.greenAccent),
              SizedBox(width: 8),
              Text("Report Submitted!", style: TextStyle(color: Colors.white)),
            ],
          ),
          content: Text(
            "Your report has been verified by On-Device AI and queued for ${_selectedAuthority}.\n\nOffline Queue Status: Stored Locally (Auto-syncs when online).",
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx); // Close dialog
                Navigator.pop(context); // Go back to Home
              },
              child:
                  const Text("OK", style: TextStyle(color: Colors.cyanAccent)),
            )
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("Report Road Hazard"),
        backgroundColor: const Color(0xFF1E293B),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ১. ক্যামেরা ইমেজ ক্যাপচার বক্স
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text("Camera triggered! Capturing road image...")),
                );
              },
              child: Container(
                height: 190,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.4)),
                ),
                child: _hasCapturedImage
                    ? Stack(
                        children: [
                          Center(
                            child: Icon(Icons.broken_image_rounded,
                                size: 70,
                                color: Colors.cyanAccent.withOpacity(0.5)),
                          ),
                          // AI Verification Badge on Image
                          Positioned(
                            top: 12,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.green.shade800.withOpacity(0.9),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified,
                                      color: Colors.white, size: 14),
                                  SizedBox(width: 4),
                                  Text("AI Verified: Real Hazard (94%)",
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8)),
                              child: const Text("Tap to Retake",
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                            ),
                          )
                        ],
                      )
                    : const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt_outlined,
                                color: Colors.cyanAccent, size: 40),
                            SizedBox(height: 8),
                            Text("Tap to capture road defect photo",
                                style: TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // ২. জিপিএস লোকেশন ব্যাজ
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.location_on, color: Colors.redAccent, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Auto-tagged GPS Location",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13)),
                        Text(
                            "Lat: 23.8103° N, Long: 90.4125° E (Mirpur Road, Dhaka)",
                            style:
                                TextStyle(color: Colors.white60, fontSize: 11)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ৩. হ্যাজার্ড ক্যাটাগরি সিলেক্টর
            const Text("Hazard Category",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: HazardType.values.map((type) {
                final isSelected = _selectedType == type;
                String label = type.toString().split('.').last;
                if (type == HazardType.severePothole) label = "Pothole";
                if (type == HazardType.openManhole) label = "Open Manhole";
                if (type == HazardType.waterloggedRoad) label = "Waterlogging";
                if (type == HazardType.roadCrack) label = "Road Crack";

                return ChoiceChip(
                  label: Text(label),
                  selected: isSelected,
                  selectedColor: Colors.cyanAccent,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.black : Colors.white,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  backgroundColor: const Color(0xFF1E293B),
                  onSelected: (val) {
                    setState(() => _selectedType = type);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ৪. Severity Slider (1 to 5)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Severity Level (AI Suggested)",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                Text("${_severity.toInt()} / 5",
                    style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ],
            ),
            Slider(
              value: _severity,
              min: 1,
              max: 5,
              divisions: 4,
              activeColor: Colors.redAccent,
              inactiveColor: Colors.grey.shade800,
              onChanged: (val) => setState(() => _severity = val),
            ),
            const SizedBox(height: 12),

            // ৫. Target Municipality Authority
            const Text("Target Municipality / Authority",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedAuthority,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF1E293B),
                  style: const TextStyle(color: Colors.white),
                  items: [
                    "Dhaka North City Corporation (DNCC)",
                    "Dhaka South City Corporation (DSCC)",
                    "Chittagong City Corporation (CCC)",
                    "Roads and Highways Department (RHD)",
                  ]
                      .map((auth) =>
                          DropdownMenuItem(value: auth, child: Text(auth)))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedAuthority = val!),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ৬. Optional Notes
            TextField(
              controller: _descController,
              maxLines: 2,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText:
                    "Optional details (e.g. Near bus stop, water depth ~1.5 ft)",
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 24),

            // ৭. Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitReport,
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isSubmitting
                      ? "Verifying & Submitting..."
                      : "SUBMIT CITIZEN REPORT",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
