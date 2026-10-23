import 'dart:io';

import 'package:flutter/material.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../models/recent_detection.dart';
import '../services/severity.dart';
import '../state/recent_detections_store.dart';
import 'citizen_report_screen.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// ড্যাশক্যামের সাম্প্রতিক ডিটেকশন — রিপোর্ট নয়, শুধু মনে করিয়ে দেওয়া।
/// ব্যবহারকারী চাইলে "Report this" দিয়ে সাধারণ রিপোর্ট স্ক্রিন খোলেন।
class RecentDetectionsScreen extends StatelessWidget {
  const RecentDetectionsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const RecentDetectionsScreen()));

  /// রিপোর্ট স্ক্রিন খোলা; জমা হলে তালিকা থেকে সরানো।
  static Future<void> reportItem(
      BuildContext context, RecentDetection item) async {
    final photo = item.photoPath;
    if (photo == null || !File(photo).existsSync()) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr.recentNoPhoto)));
      return;
    }
    final submitted = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => CitizenReportScreen(
        prefill: ReportPrefill(
          photoPath: photo,
          capturedAt: item.time,
          latitude: item.latitude,
          longitude: item.longitude,
          gpsAccuracy: item.gpsAccuracy,
        ),
      ),
    ));
    if (submitted == true) await recentDetections.remove(item.id);
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.recentClearTitle, style: TextStyle(color: pal.text)),
        content:
            Text(tr.recentClearBody, style: TextStyle(color: pal.textMuted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr.cancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr.clearAll, style: TextStyle(color: pal.danger))),
        ],
      ),
    );
    if (ok == true) await recentDetections.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: recentDetections,
      builder: (context, _) {
        final items = recentDetections.items;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr.recentTitle),
            actions: [
              if (items.isNotEmpty)
                TextButton(
                  onPressed: () => _confirmClear(context),
                  child: Text(tr.clearAll, style: TextStyle(color: pal.danger)),
                ),
            ],
          ),
          body: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: pal.surface,
              child: Text(
                tr.recentExplain(num0(kRecentDetectionRetention.inDays)),
                style: TextStyle(color: pal.textMuted, fontSize: 12),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(tr.recentEmpty,
                          style: TextStyle(color: pal.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _tile(context, items[i]),
                    ),
            ),
          ]),
        );
      },
    );
  }

  Widget _tile(BuildContext context, RecentDetection d) {
    final photo = d.photoPath;
    final when = dateFmt('dd MMM, hh:mm a').format(d.time);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 96,
              height: 72,
              child: photo != null && File(photo).existsSync()
                  ? Image.file(File(photo), fit: BoxFit.cover)
                  : ColoredBox(
                      color: pal.surfaceAlt,
                      child: Icon(Icons.image_not_supported_outlined,
                          color: pal.outline)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  '${d.type.emoji} ${d.type.label} · ${num0((d.confidence * 100).round())}%',
                  style:
                      TextStyle(color: pal.text, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                  tr.severityLine(
                      num0(d.severity), severityLevelName(d.severity)),
                  style: TextStyle(color: pal.textMuted, fontSize: 12)),
              Text(when, style: TextStyle(color: pal.textMuted, fontSize: 12)),
              Text(
                  d.hasLocation
                      ? '${d.latitude!.toStringAsFixed(5)}, ${d.longitude!.toStringAsFixed(5)}${d.gpsAccuracy == null ? '' : ' · ${tr.plusMinusMeters(num0(d.gpsAccuracy!.round()))}'}'
                      : tr.noGpsThen,
                  style: TextStyle(color: pal.textMuted, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          TextButton(
            onPressed: () => recentDetections.remove(d.id),
            child: Text(tr.dismiss, style: TextStyle(color: pal.textMuted)),
          ),
          const SizedBox(width: 6),
          ElevatedButton.icon(
            onPressed: d.type == HazardType.unknown
                ? null
                : () => reportItem(context, d),
            icon: const Icon(Icons.flag_rounded, size: 16),
            label: Text(tr.reportThis),
            style: ElevatedButton.styleFrom(
                backgroundColor: pal.primary, foregroundColor: pal.onPrimary),
          ),
        ]),
      ]),
    );
  }
}
