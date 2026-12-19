import 'package:flutter/material.dart';
import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../models/analytics_data.dart';
import '../services/report_view.dart';

/// Numeric labels remain readable without the painter, color or a tooltip.
class ProportionBar extends CustomPainter {
  final double value;
  final Color color, track;
  const ProportionBar(this.value, this.color, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    void bar(double width, Color fill) {
      if (width <= 0) return;
      canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, width, size.height),
              const Radius.circular(5)),
          Paint()..color = fill);
    }

    bar(size.width, track);
    bar(size.width * value.clamp(0, 1), color);
  }

  @override
  bool shouldRepaint(ProportionBar old) =>
      old.value != value || old.color != color || old.track != track;
}

class Panel extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final IconData icon;
  const Panel(this.title, this.children,
      {this.icon = Icons.insights_rounded, super.key});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: Space.lg),
      child: Material(
          color: pal.surface,
          shape: RoundedRectangleBorder(
              borderRadius: Radii.lgAll, side: BorderSide(color: pal.outline)),
          child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Icon(icon, color: pal.primary),
                      const SizedBox(width: Space.sm),
                      Expanded(
                          child: Semantics(
                              header: true,
                              child: Text(title,
                                  style: TextStyle(
                                      fontSize: TypeScale.title,
                                      fontWeight: FontWeight.bold,
                                      color: pal.text))))
                    ]),
                    const SizedBox(height: Space.md),
                    ...children
                  ]))));
}

class AnalysisPanel extends StatefulWidget {
  final Section section;
  const AnalysisPanel(this.section, {super.key});
  @override
  State<AnalysisPanel> createState() => _PanelState();
}

class _PanelState extends State<AnalysisPanel> {
  int limit = 36;
  Color color(Line item) {
    final l = context.l10n;
    final key = item.category;
    if (key is ComplaintStatus) return key.color;
    if (key is HazardType) {
      return [
        pal.danger,
        pal.warning,
        pal.info,
        pal.primary,
        pal.neutral
      ][key.index];
    }
    if (key is int) {
      return [
        pal.neutral,
        pal.success,
        pal.primary,
        pal.info,
        pal.warning,
        pal.danger
      ][key];
    }
    if (key == l.anRepairEvents) return pal.success;
    if (key == l.anReopenEvents) return pal.warning;
    return pal.primary;
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    return Panel(section.heading, [
      for (final line in section.lines.take(limit))
        Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Semantics(
                label: [line.label, line.value].join(' '),
                excludeSemantics: true,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: Space.md,
                          children: [
                            Text(line.label,
                                style: TextStyle(
                                    color: line.value.isEmpty
                                        ? pal.textMuted
                                        : pal.text,
                                    fontSize: line.value.isEmpty
                                        ? TypeScale.caption
                                        : TypeScale.body)),
                            if (line.value.isNotEmpty)
                              Text(line.value,
                                  style: TextStyle(
                                      color: pal.primary,
                                      fontWeight: FontWeight.bold)),
                          ]),
                      if (line.fraction != null) ...[
                        const SizedBox(height: Space.sm),
                        CustomPaint(
                            size: const Size(double.infinity, 9),
                            painter: ProportionBar(
                                line.fraction!, color(line), pal.surfaceAlt))
                      ]
                    ]))),
      if (limit < section.lines.length)
        TextButton(
            onPressed: () => setState(() => limit += 36),
            child: Text(context.l10n.anMore))
    ]);
  }
}

class ObservationCard extends StatelessWidget {
  final ReportView view;
  final Observation row;
  const ObservationCard(this.view, this.row, {super.key});
  @override
  Widget build(BuildContext context) {
    final l = view.l;
    final age = row.age(view.data.now);
    final late = row.late(view.data.now);
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${typeText(l, row.type)} · ${row.authority.shortName}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${row.ref ?? l.anUnknown} · ${view.stamp(row.submitted)}',
              style:
                  TextStyle(color: pal.textMuted, fontSize: TypeScale.caption)),
          Text(
              '${statusText(l, row.status)} · ${l.severityWord} — ${severityText(l, row.severity)}'),
          Text(view.source(row), style: TextStyle(color: pal.primary)),
          if (age != null) Text('${l.anPendingAge} · ${view.hours(age)}'),
          if (row.status != ComplaintStatus.repaired)
            Text('${l.anDeadline} · ${view.stamp(row.deadline)}')
          else
            Text('${l.anResolved} · ${view.stamp(row.resolved)}'),
          if (late != null)
            Text('${l.anOverdue} · ${view.hours(late)}',
                style:
                    TextStyle(color: pal.danger, fontWeight: FontWeight.bold)),
          const Divider()
        ]));
  }
}
