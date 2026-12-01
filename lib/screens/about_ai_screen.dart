import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../services/model_info.dart';
import '../services/tflite_service.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';
import '../widgets/brand_logo.dart';

/// "About the AI / AI সম্পর্কে": মডেল কী, কত দ্রুত (এই ফোনে মাপা), ট্রেনিংয়ে কত নির্ভুল,
/// কোথায় ভুল করে — আর সবসময় একজন officer যাচাই করেন।
class AboutAiScreen extends StatefulWidget {
  const AboutAiScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const AboutAiScreen()));

  @override
  State<AboutAiScreen> createState() => _AboutAiScreenState();
}

class _AboutAiScreenState extends State<AboutAiScreen> {
  final _tflite = TFLiteService();
  late final Future<ModelMetrics> _metrics = ModelMetrics.load();
  bool _measuring = false;
  String? _measureError;

  /// বান্ডেল করা ছবিতে মডেল কয়েকবার চালিয়ে এই ফোনের গতি মাপা।
  Future<void> _measure() async {
    setState(() {
      _measuring = true;
      _measureError = null;
    });
    try {
      await _tflite.loadModel();
      if (!_tflite.isModelLoaded) {
        throw StateError(_tflite.loadError ?? tr.modelNotLoaded);
      }
      final bytes =
          (await rootBundle.load(kSelfTestImageAsset)).buffer.asUint8List();
      for (var i = 0; i < kQuickBenchmarkRuns; i++) {
        await _tflite.detectImageBytes(bytes);
        if (mounted) setState(() {});
      }
    } catch (e) {
      _measureError = "$e";
    }
    if (mounted) setState(() => _measuring = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr.aboutAiTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // অ্যাপের পরিচয়: লোগো ও নাম
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 18),
            child: Column(children: [
              const BrandLogo(size: 80),
              const SizedBox(height: 8),
              Text(tr.appTitle,
                  style: TextStyle(
                      color: pal.text,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
            ]),
          ),
          _card(
            icon: Icons.verified_user_rounded,
            color: pal.success,
            title: tr.aiOfficerChecksTitle,
            child: Text(tr.aiOfficerChecksBody, style: _body),
          ),
          _card(
            icon: Icons.memory_rounded,
            color: pal.primary,
            title: tr.aiModelTitle,
            child: Column(children: [
              _row(tr.aiRowType, tr.aiTypeValue),
              _row(tr.aiRowPrecision,
                  kModelIsInt8Quantized ? tr.aiInt8 : "float32"),
              _row(tr.aiRowInput,
                  tr.aiInputValue(num0(_tflite.inputSize ?? 416))),
              _row(tr.aiRowVersion, kModelVersion),
              _row(
                  tr.aiRowClasses,
                  [
                    for (final l in _tflite.labels)
                      hazardTypeFromModelLabel(l)?.label ?? l
                  ].join(", ")),
              _row(tr.aiRowRunsOn, tr.aiRunsOnValue(_tflite.delegateName)),
              _row(
                  tr.aiRowVerified,
                  tr.aiVerifiedValue(
                      num0((kPhotoConfidenceThreshold * 100).round()))),
              _row(
                  tr.aiRowDashcam,
                  tr.aiDashcamValue(
                      num0((kAlertConfidenceThreshold * 100).round()),
                      num0(kConfirmMinHits),
                      num0(kConfirmWindowFrames))),
            ]),
          ),
          _speedCard(),
          FutureBuilder<ModelMetrics>(
            future: _metrics,
            builder: (context, snap) => snap.hasData
                ? _accuracyCard(snap.data!)
                : const SizedBox.shrink(),
          ),
          _card(
            icon: Icons.report_problem_rounded,
            color: pal.warning,
            title: tr.aiWeaknessesTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final w in modelKnownWeaknesses())
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text("• $w", style: _body),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _speedCard() {
    final s = _tflite.stats;
    String ms(double? v) => v == null ? "—" : tr.msValue(v.toStringAsFixed(1));
    final avg = s.average;
    return _card(
      icon: Icons.speed_rounded,
      color: pal.accent,
      title: tr.aiSpeedTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (s.count == 0)
          Text(tr.aiNotMeasured, style: _body)
        else ...[
          _row(tr.aiAverage, ms(avg)),
          _row(tr.aiP95, ms(s.percentile(95))),
          _row(tr.aiFastSlow, "${ms(s.min)} / ${ms(s.max)}"),
          _row(tr.aiFps,
              avg == null || avg == 0 ? "—" : (1000 / avg).toStringAsFixed(0)),
          _row(tr.aiMeasuredOn, tr.aiLastInferences(num0(s.count))),
        ],
        if (_measureError != null)
          Text(tr.aiCouldntMeasure('$_measureError'),
              style: TextStyle(color: pal.danger, fontSize: 12)),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            onPressed: _measuring ? null : _measure,
            icon: _measuring
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.timer_rounded),
            label: Text(_measuring
                ? tr.aiMeasuring
                : tr.aiMeasureNow(num0(kQuickBenchmarkRuns))),
          ),
        ),
      ]),
    );
  }

  Widget _accuracyCard(ModelMetrics m) {
    String pct(double v) => v.isNaN ? "—" : '${num0((v * 100).round())}%';
    TableRow line(String name, ClassMetrics? c, {bool bold = false}) {
      final style = TextStyle(
          color: pal.text,
          fontSize: 13,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal);
      Widget cell(String t) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(t, style: style, textAlign: TextAlign.right));
      return TableRow(children: [
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(name, style: style)),
        cell(c == null ? "—" : pct(c.precision)),
        cell(c == null ? "—" : pct(c.recall)),
        cell(c == null ? "—" : pct(c.mAP50)),
      ]);
    }

    return _card(
      icon: Icons.analytics_rounded,
      color: pal.info,
      title: tr.aiAccuracyTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (m.placeholder)
          Text(tr.aiTrainingMissing,
              style: TextStyle(color: pal.caution, fontSize: 13))
        else ...[
          Table(
            columnWidths: const {0: FlexColumnWidth(2.2)},
            children: [
              TableRow(children: [
                Text(tr.aiColClass, style: _head),
                Text(tr.aiColPrecision,
                    style: _head, textAlign: TextAlign.right),
                Text(tr.aiColRecall, style: _head, textAlign: TextAlign.right),
                Text("mAP50", style: _head, textAlign: TextAlign.right),
              ]),
              for (final e in m.classes.entries)
                line(hazardTypeFromModelLabel(e.key)?.label ?? e.key, e.value),
              line(tr.aiAllClasses, m.overall, bold: true),
            ],
          ),
          const SizedBox(height: 8),
          Text(tr.aiPrecisionExplain,
              style: TextStyle(color: pal.textMuted, fontSize: 12)),
          for (final n in m.notes)
            Text("• $n", style: TextStyle(color: pal.textMuted, fontSize: 12)),
          if (m.source != null)
            Text(
                tr.aiSource(
                    '${m.source}${m.generatedAt == null ? '' : ' · ${m.generatedAt}'}'),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
        ],
      ]),
    );
  }

  static TextStyle get _body => TextStyle(color: pal.textMuted, fontSize: 14);
  static TextStyle get _head => TextStyle(
      color: pal.textMuted, fontSize: 12, fontWeight: FontWeight.bold);

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 120,
              child: Text(label,
                  style: TextStyle(color: pal.textMuted, fontSize: 13))),
          Expanded(
              child:
                  Text(value, style: TextStyle(color: pal.text, fontSize: 13))),
        ]),
      );

  Widget _card(
          {required IconData icon,
          required Color color,
          required String title,
          required Widget child}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title,
                  style: TextStyle(
                      color: pal.text,
                      fontSize: 15,
                      fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 10),
          child,
        ]),
      );
}
