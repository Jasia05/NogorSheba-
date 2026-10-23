import 'package:flutter/material.dart';

import '../config/app_constants.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// ডেটা ও লাইসেন্সের কৃতজ্ঞতা স্বীকার (attribution)।
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  static void open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const CreditsScreen()));

  @override
  Widget build(BuildContext context) {
    final entries = [
      (
        tr.creditBoundaryTitle,
        tr.creditBoundaryText,
        'https://data.humdata.org/dataset/cod-ab-bgd',
      ),
      (
        tr.creditMapTitle,
        tr.creditMapText,
        'https://www.openstreetmap.org/copyright',
      ),
      (
        tr.creditModelTitle,
        tr.creditModelText(kModelVersion),
        'https://www.ultralytics.com/license',
      ),
      (
        tr.creditPhotoTitle,
        tr.creditPhotoText,
        'https://commons.wikimedia.org/wiki/File:Potholes_in_Bengaluru_road.jpg',
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.credits),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (title, text, link) in entries)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: pal.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: pal.text, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(text,
                      style: TextStyle(color: pal.textMuted, fontSize: 13)),
                  const SizedBox(height: 6),
                  SelectableText(link,
                      style: TextStyle(color: pal.primary, fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
