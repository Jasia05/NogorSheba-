import 'package:flutter/material.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../models/analytics_data.dart';
import '../services/report_view.dart';
import 'analytics_panel.dart';

class FilterEditor extends StatefulWidget {
  final ReportView view;
  final ValueChanged<Selection> apply;
  const FilterEditor(this.view, this.apply, {super.key});
  @override
  State<FilterEditor> createState() => _FilterEditorState();
}

class _FilterEditorState extends State<FilterEditor> {
  late final initial = widget.view.data.filters;
  late final query = TextEditingController(text: initial.search);
  late HazardType? type = initial.type;
  late ComplaintStatus? status = initial.status;
  late MunicipalityAuthority? authority = initial.authority;
  late int? severity = initial.severity;
  late bool overdue = initial.overdue;
  late DateTime? from = initial.from, to = initial.to;
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  void submit() => widget.apply(Selection(
      search: query.text.trim(),
      type: type,
      status: status,
      severity: severity,
      authority: authority,
      overdue: overdue,
      from: from,
      to: to));
  Future<void> range() async {
    final today = civil(widget.view.data.now);
    final chosen = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1970),
        lastDate: DateTime(today.year, today.month, today.day),
        initialDateRange: from != null && to != null
            ? DateTimeRange(start: from!, end: to!)
            : null);
    if (chosen != null && mounted) {
      setState(() {
        from = chosen.start;
        to = chosen.end;
      });
    }
  }

  Widget choices<T extends Object>(String title, Iterable<T> options, T? value,
      String Function(T) label, ValueChanged<T?> change) {
    return Padding(
        padding: const EdgeInsets.only(top: Space.lg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          Wrap(spacing: Space.sm, children: [
            for (final item in <T?>[null, ...options])
              ChoiceChip(
                  label: Text(item == null ? context.l10n.anAll : label(item)),
                  selected: item == value,
                  onSelected: (_) => setState(() => change(item)))
          ])
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final permitted =
        widget.view.data.scope.rows.map((e) => e.authority).toSet();
    return Panel(
        l.anSearch,
        [
          TextField(
              controller: query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => submit(),
              maxLength: 96,
              decoration: InputDecoration(
                  labelText: l.anQuery,
                  helperText: l.anHint,
                  helperMaxLines: 6,
                  suffixIcon: IconButton(
                      tooltip: l.anClear,
                      onPressed: query.clear,
                      icon: const Icon(Icons.clear)))),
          const SizedBox(height: Space.sm),
          OutlinedButton.icon(
              onPressed: range,
              icon: const Icon(Icons.calendar_month),
              label: Text(from == null || to == null
                  ? l.anChoose
                  : '${widget.view.date(from!)} – ${widget.view.date(to!)}')),
          if (from != null || to != null)
            TextButton(
                onPressed: () => setState(() {
                      from = null;
                      to = null;
                    }),
                child: Text(l.anClearDates)),
          choices(l.anType, HazardType.values, type, (t) => typeText(l, t),
              (t) => type = t),
          choices(l.severityWord, [1, 2, 3, 4, 5, 0], severity,
              (i) => severityText(l, i), (i) => severity = i),
          choices(l.anStatus, ComplaintStatus.values, status,
              (s) => statusText(l, s), (s) => status = s),
          if (permitted.length > 1)
            choices(l.anAuthority, permitted, authority, (a) => a.shortName,
                (a) => authority = a),
          CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.anDueOnly),
              value: overdue,
              onChanged: (v) => setState(() => overdue = v ?? false)),
          FilledButton(onPressed: submit, child: Text(l.anApply)),
          TextButton(
              onPressed: () => widget.apply(const Selection()),
              child: Text(l.gisReset))
        ],
        icon: Icons.tune);
  }
}
