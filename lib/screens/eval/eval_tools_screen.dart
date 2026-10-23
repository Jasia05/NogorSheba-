import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../state/eval_store.dart';
import 'benchmark_screen.dart';
import 'field_test_screen.dart';
import 'sus_survey_screen.dart';
import '../../config/app_theme.dart';

/// মূল্যায়নের টুল (সেটিংসে লুকানো): মাঠ-পরীক্ষা, বেঞ্চমার্ক, SUS জরিপ — CSV এক্সপোর্ট।
class EvalToolsScreen extends StatefulWidget {
  const EvalToolsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const EvalToolsScreen()));

  @override
  State<EvalToolsScreen> createState() => _EvalToolsScreenState();
}

class _EvalToolsScreenState extends State<EvalToolsScreen> {
  @override
  void initState() {
    super.initState();
    evalStore.load();
  }

  Future<void> _export(String name, bool empty, String Function() csv) async {
    if (empty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.nothingToExport)));
      return;
    }
    await evalStore.shareCsv(name, csv());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.evalToolsTitle),
      ),
      body: ListenableBuilder(
        listenable: evalStore,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.evalToolsNote,
                style: TextStyle(color: pal.textMuted, fontSize: 14)),
            const SizedBox(height: 12),
            _tool(
              icon: Icons.add_road_rounded,
              title: l.fieldTestTitle,
              sub: l.fieldTestSub,
              count: evalStore.fieldTests.length,
              open: () => FieldTestScreen.open(context),
              export: () => _export('nogorsheba_field_test',
                  evalStore.fieldTests.isEmpty, evalStore.fieldTestCsv),
            ),
            _tool(
              icon: Icons.speed_rounded,
              title: l.benchTitle,
              sub: l.benchSub,
              count: evalStore.benchmarks.length,
              open: () => BenchmarkScreen.open(context),
              export: () => _export('nogorsheba_benchmark',
                  evalStore.benchmarks.isEmpty, evalStore.benchmarkCsv),
            ),
            _tool(
              icon: Icons.fact_check_rounded,
              title: l.susTitle,
              sub: l.susSub,
              count: evalStore.sus.length,
              open: () => SusSurveyScreen.open(context),
              export: () => _export(
                  'nogorsheba_sus', evalStore.sus.isEmpty, evalStore.susCsv),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tool({
    required IconData icon,
    required String title,
    required String sub,
    required int count,
    required VoidCallback open,
    required VoidCallback export,
  }) =>
      Card(
        color: pal.surface,
        margin: const EdgeInsets.only(bottom: 12),
        child: Column(children: [
          ListTile(
            leading: Icon(icon, color: pal.accent, size: 30),
            title: Text(title,
                style: TextStyle(
                    color: pal.text,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            subtitle: Text("$sub · ${num0(count)}",
                style: TextStyle(color: pal.textMuted, fontSize: 13)),
            trailing: Icon(Icons.chevron_right, color: pal.textMuted),
            onTap: open,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: export,
              icon: const Icon(Icons.ios_share_rounded),
              label: Text(context.l10n.exportCsv),
            ),
          ),
        ]),
      );
}
