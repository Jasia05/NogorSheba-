import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/hazard_model.dart';

class OfflineReportsScreen extends StatefulWidget {
  const OfflineReportsScreen({super.key});

  @override
  State<OfflineReportsScreen> createState() => _OfflineReportsScreenState();
}

class _OfflineReportsScreenState extends State<OfflineReportsScreen> {
  bool _isSyncing = false;

  void _syncAll() {
    setState(() => _isSyncing = true);
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        for (var h in dummyHazards) {
          h.isSynced = true;
        }
        _isSyncing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("All offline reports synced successfully!"),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Offline Queue & Sync"),
        backgroundColor: const Color(0xFF1E293B),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blueGrey.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Offline Incident Cache",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "${dummyHazards.where((h) => !h.isSynced).length} items pending sync",
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _isSyncing ? null : _syncAll,
                  icon: _isSyncing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: const Text("Sync Now"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: dummyHazards.length,
              itemBuilder: (ctx, i) {
                final h = dummyHazards[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: h.isSynced
                        ? Colors.green.shade100
                        : Colors.amber.shade100,
                    child: Icon(
                      h.isSynced ? Icons.cloud_done : Icons.cloud_off,
                      color: h.isSynced ? Colors.green : Colors.amber.shade800,
                    ),
                  ),
                  title: Text("${h.typeName} (Severity: ${h.severity}/5)"),
                  subtitle: Text(
                    "Time: ${DateFormat('hh:mm a').format(h.timestamp)} | Lat: ${h.latitude}",
                  ),
                  trailing: Text(
                    h.isSynced ? "Synced" : "Pending",
                    style: TextStyle(
                      color: h.isSynced ? Colors.green : Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
