import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../state/demo_data.dart';
import '../state/hazard_store.dart';

/// শুধু debug build-এ দেখা যায়: ডেমো রিপোর্টগুলো লোকাল স্টোরে যোগ করে।
class DemoDataButton extends StatelessWidget {
  const DemoDataButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();
    return IconButton(
      tooltip: "Load demo data (debug only)", // debug-only
      icon: const Icon(Icons.dataset_outlined),
      onPressed: () {
        final added = hazardStore.loadDemoData(buildDemoReports());
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(added > 0
              ? "Loaded $added demo reports"
              : "Demo data is already loaded"),
        ));
      },
    );
  }
}
