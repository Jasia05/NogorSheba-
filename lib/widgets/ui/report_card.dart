import 'package:flutter/material.dart';

import '../../config/app_theme.dart';
import '../../config/design_tokens.dart';
import '../../l10n/l10n.dart';
import '../../models/hazard_model.dart';
import '../complaint_widgets.dart';

/// তালিকার রিপোর্ট কার্ড: ছবি, ধরন (আইকন + নাম), ছোট ঠিকানা, সময়, অবস্থা ও গুরুত্ব।
class ReportCard extends StatelessWidget {
  final HazardReport report;
  final VoidCallback? onTap;

  /// কার্ডের নিচে বাড়তি অংশ (যেমন অগ্রগতির রেখা, "সত্যিই ঠিক হয়েছে?")।
  final Widget? footer;

  const ReportCard({super.key, required this.report, this.onTap, this.footer});

  @override
  Widget build(BuildContext context) {
    final r = report;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: Space.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ComplaintThumbnail(
                      photoPath: r.photoPath,
                      photoUrl: r.photoUrl,
                      fallbackIcon: r.typeIcon,
                      size: Sizes.thumb),
                  const SizedBox(width: Space.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(r.typeIcon, size: 20, color: pal.text),
                          const SizedBox(width: Space.xs + 2),
                          Expanded(
                            child: Text(r.typeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall),
                          ),
                        ]),
                        const SizedBox(height: Space.xxs),
                        Text(r.placeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall),
                        Text(dateFmt('d MMM, h:mm a').format(r.timestamp),
                            style: text.labelSmall),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    ExcludeSemantics(
                      child: Icon(Icons.chevron_right_rounded,
                          color: pal.textMuted),
                    ),
                ],
              ),
              const SizedBox(height: Space.sm + 2),
              Wrap(
                spacing: Space.md,
                runSpacing: Space.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(status: r.status, citizenView: true),
                  SeverityBadge(severity: r.severity),
                ],
              ),
              if (footer != null) ...[
                const SizedBox(height: Space.md),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
