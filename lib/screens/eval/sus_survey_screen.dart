import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../services/evaluation.dart';
import '../../state/eval_store.dart';
import '../../config/app_theme.dart';

/// System Usability Scale (SUS): ১০টি প্রশ্ন, ১–৫। অংশগ্রহণকারী নিজের ভাষা বাছেন
/// (অ্যাপের ভাষা না বদলিয়ে)। ফল এই ফোনে থাকে; CSV পাঠানো যায়।
class SusSurveyScreen extends StatefulWidget {
  const SusSurveyScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const SusSurveyScreen()));

  @override
  State<SusSurveyScreen> createState() => _SusSurveyScreenState();
}

class _SusSurveyScreenState extends State<SusSurveyScreen> {
  late Locale _lang = Locale(tr.localeName.startsWith('bn') ? 'bn' : 'en');
  List<int?> _answers = List.filled(10, null);
  SusResponse? _submitted;
  bool _showMissing = false;

  AppLocalizations get s => lookupAppLocalizations(_lang);

  List<String> get _questions => [
        s.susQ1,
        s.susQ2,
        s.susQ3,
        s.susQ4,
        s.susQ5,
        s.susQ6,
        s.susQ7,
        s.susQ8,
        s.susQ9,
        s.susQ10,
      ];

  List<String> get _scale =>
      [s.susScale1, s.susScale2, s.susScale3, s.susScale4, s.susScale5];

  @override
  void initState() {
    super.initState();
    evalStore.load();
  }

  Future<void> _submit() async {
    final missing = _answers.where((a) => a == null).length;
    if (missing > 0) {
      setState(() => _showMissing = true);
      return;
    }
    final r = SusResponse(evalStore.nextParticipant(), DateTime.now(),
        _lang.languageCode, [for (final a in _answers) a!]);
    await evalStore.addSus(r);
    setState(() => _submitted = r);
  }

  void _next() => setState(() {
        _answers = List.filled(10, null);
        _submitted = null;
        _showMissing = false;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(s.susTitle),
        actions: [
          // শুধু এই জরিপের ভাষা
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'bn', label: Text('বাংলা')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {_lang.languageCode},
            onSelectionChanged: (v) => setState(() => _lang = Locale(v.first)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: evalStore,
        builder: (context, _) =>
            _submitted == null ? _form() : _thanks(_submitted!),
      ),
    );
  }

  Widget _form() {
    final missing = _answers.where((a) => a == null).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(s.susParticipant(evalStore.nextParticipant()),
            style: TextStyle(
                color: pal.accent, fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(s.susIntro, style: TextStyle(color: pal.textMuted, fontSize: 15)),
        const SizedBox(height: 12),
        for (var i = 0; i < 10; i++) _question(i),
        if (_showMissing && missing > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(s.susAnswerAll(num0(missing)),
                style: TextStyle(
                    color: pal.warning,
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
          ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: pal.accent,
              foregroundColor: pal.onPrimary),
          child: Text(s.susSubmit,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 16),
        _results(),
      ],
    );
  }

  Widget _question(int i) {
    final unanswered = _showMissing && _answers[i] == null;
    return Card(
      color: pal.surface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: unanswered ? pal.warning : Colors.transparent),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.susQuestionOf(num0(i + 1)),
              style: TextStyle(color: pal.textMuted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(_questions[i], style: TextStyle(color: pal.text, fontSize: 16)),
          const SizedBox(height: 8),
          RadioGroup<int>(
            groupValue: _answers[i],
            onChanged: (v) => setState(() => _answers[i] = v),
            child: Column(children: [
              for (var v = 1; v <= 5; v++)
                RadioListTile<int>(
                  value: v,
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text("${num0(v)} · ${_scale[v - 1]}",
                      style: TextStyle(color: pal.text, fontSize: 14)),
                ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _thanks(SusResponse r) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.check_circle_rounded, color: pal.success, size: 72),
          const SizedBox(height: 12),
          Text(s.susThanks(r.score.toStringAsFixed(1), susAdjective(r.score)),
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: pal.text, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _next,
            style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: pal.accent,
                foregroundColor: pal.onPrimary),
            child: Text(s.susNext),
          ),
          const SizedBox(height: 16),
          _results(),
        ],
      );

  Widget _results() {
    if (evalStore.sus.isEmpty) return const SizedBox.shrink();
    final ms = meanSd([for (final r in evalStore.sus) r.score]);
    return Text(
        s.susResults(num0(evalStore.sus.length), ms.mean.toStringAsFixed(1),
            ms.sd.toStringAsFixed(1)),
        style: TextStyle(color: pal.textMuted, fontSize: 14));
  }
}
