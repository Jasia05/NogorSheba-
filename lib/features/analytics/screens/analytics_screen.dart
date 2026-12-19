import '../../offline/widgets/freshness.dart';
import 'package:flutter/material.dart';
import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../state/auth_controller.dart';
import '../../../state/hazard_store.dart';
import '../../../services/sync_service.dart';
import '../../profile/services/account_security.dart';
import '../models/analytics_data.dart';
import '../controllers/analytics_controller.dart';
import '../services/report_view.dart';
import '../services/report_export.dart';
import '../widgets/analytics_panel.dart';
import '../widgets/filters.dart';

enum _Page { distribution, history, performance, comparison }

/// Each route owns its session and discards it when the route closes.
class AnalyticsScreen extends StatefulWidget {
  final AnalyticsController? controller;
  const AnalyticsScreen({this.controller, super.key});
  static void open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const AnalyticsScreen()));
  @override
  State<AnalyticsScreen> createState() => _AnalyticsState();
}

class _AnalyticsState extends State<AnalyticsScreen> {
  late final controller = widget.controller ??
      AnalyticsController(
          auth: authController,
          identity: accountSecurity?.backend,
          store: hazardStore,
          sync: syncService);
  _Page page = _Page.distribution;
  bool editing = false;
  int limit = 15;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void apply(Selection selection) {
    controller.apply(selection);
    setState(() {
      editing = false;
      limit = 15;
    });
  }

  Future<void> share(Format format) async {
    final l = context.l10n;
    try {
      if (await controller.export(format, l)) return;
    } catch (_) {
      /* Never surface private paths or platform exception details. */
    }
    if (mounted && controller.active) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.anExportError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final active = controller.active;
          final ready = controller.data != null;
          final editor = editing && ready;
          return PopScope(
              canPop: !editor,
              onPopInvokedWithResult: (popped, _) {
                if (!popped && editor) setState(() => editing = false);
              },
              child: Scaffold(
                  appBar: AppBar(
                      title: Text(editor ? l.anSearch : l.anTitle,
                          style: const TextStyle(fontSize: TypeScale.title)),
                      actions: [
                        if (ready && !editor)
                          IconButton(
                              onPressed:
                                  controller.busy ? null : controller.refresh,
                              tooltip: l.anRefresh,
                              icon: const Icon(Icons.refresh))
                      ]),
                  body: SafeArea(
                      child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 680),
                              child: SingleChildScrollView(
                                  key: ValueKey((editor, active)),
                                  padding: const EdgeInsets.all(Space.lg),
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  child: !active
                                      ? Text(l.anNoSession)
                                      : controller.failed
                                          ? Column(children: [
                                              Text(l.anLoadError),
                                              TextButton(
                                                  onPressed: controller.refresh,
                                                  child: Text(l.retry))
                                            ])
                                          : !ready
                                              ? CircularProgressIndicator(
                                                  semanticsLabel: l.anLoading)
                                              : editor
                                                  ? FilterEditor(
                                                      controller.view(l), apply)
                                                  : dashboard(
                                                      controller.view(l))))))));
        });
  }

  Widget dashboard(ReportView v) {
    final l = v.l;
    final data = v.data;
    final busy = controller.busy;
    final names = {
      _Page.distribution: l.anDistribution,
      _Page.history: l.anHistory,
      _Page.performance: l.anPerf,
      _Page.comparison: l.anCompare
    };
    final sections = switch (page) {
      _Page.distribution => v.distributions,
      _Page.history => [v.trends],
      _Page.performance => [v.performance, v.monthly],
      _Page.comparison => v.comparison
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
          v.scope,
          [
            Freshness(controller.sync),
            // Freshness already renders the account-specific success time.
            for (final line in v.contextLines.skip(2).where((e) => e.label != l.anLast))
              Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: Text([
                    line.label,
                    if (line.value.isNotEmpty) line.value
                  ].join(' · '))),
            FilledButton.icon(
                icon: const Icon(Icons.tune),
                label: Text(l.anSearch),
                onPressed: busy ? null : () => setState(() => editing = true)),
            if (data.filters.active)
              TextButton(
                  onPressed: busy ? null : () => apply(const Selection()),
                  child: Text(l.gisReset))
          ],
          icon: v.online == false ? Icons.cloud_off : Icons.storage_rounded),
      Panel(
          l.anOverview,
          [
            for (final line in v.overview.lines)
              Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: line.value.isEmpty
                      ? Text(line.label, style: TextStyle(color: pal.textMuted))
                      : Row(children: [
                          Expanded(child: Text(line.label)),
                          Text(line.value,
                              style: TextStyle(
                                  color: pal.primary,
                                  fontSize: TypeScale.title,
                                  fontWeight: FontWeight.w700))
                        ])),
          ],
          icon: Icons.dashboard_outlined),
      Panel(
          l.anExport,
          [
            Text(l.anExportNote),
            if (busy) ...[
              Text(l.anExporting),
              LinearProgressIndicator(semanticsLabel: l.anExporting)
            ] else
              Wrap(spacing: Space.sm, children: [
                OutlinedButton.icon(
                    icon: const Icon(Icons.grid_on),
                    onPressed: () => share(Format.csv),
                    label: Text(l.anCsv)),
                OutlinedButton.icon(
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () => share(Format.pdf),
                    label: Text(l.anPdf))
              ])
          ],
          icon: Icons.ios_share),
      if (data.rows.isNotEmpty) ...[
        Wrap(spacing: Space.sm, children: [
          for (final entry in names.entries)
            ChoiceChip(
                label: Text(entry.value),
                selected: entry.key == page,
                onSelected: (_) => setState(() => page = entry.key))
        ]),
        if (page == _Page.history)
          Wrap(spacing: Space.sm, children: [
            for (final p in Period.values)
              ChoiceChip(
                  label: Text(v.periodLabel(p)),
                  selected: p == v.period,
                  onSelected: busy ? null : (_) => controller.group(p))
          ]),
        const SizedBox(height: Space.md),
        for (final section in sections)
          AnalysisPanel(section,
              key: ValueKey((section.heading, data.filters))),
        Panel(
            '${l.anResults} · ${v.number(data.rows.length)}',
            [
              for (final r in data.rows.take(limit)) ObservationCard(v, r),
              if (data.rows.length > limit)
                TextButton(
                    onPressed: () => setState(() => limit += 15),
                    child: Text(l.anMore))
            ],
            icon: Icons.list_alt)
      ]
    ]);
  }
}
