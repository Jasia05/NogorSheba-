import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../config/app_constants.dart';
import '../../l10n/l10n.dart';
import '../../models/hazard_model.dart';
import '../../services/evaluation.dart';
import '../../services/location_service.dart';
import '../../services/photo_storage.dart';
import '../../services/report_assessment.dart';
import '../../services/tflite_service.dart';
import '../../state/eval_store.dart';
import '../../config/app_theme.dart';

/// কম থ্রেশহোল্ডে সব ডিটেকশন রাখা হয় — tools/field_eval.py পরে যেকোনো থ্রেশহোল্ডে
/// আবার হিসাব করতে পারে।
const double _rawThreshold = 0.10;

/// মাঠ-পরীক্ষা: রাস্তায় ছবি তুলুন, আসলে কী আছে চিহ্নিত করুন; AI-র উত্তর, নিশ্চয়তা,
/// সময়, GPS ও আলো রেকর্ড হয়।
class FieldTestScreen extends StatefulWidget {
  const FieldTestScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const FieldTestScreen()));

  @override
  State<FieldTestScreen> createState() => _FieldTestScreenState();
}

class _Pending {
  final String photoPath;
  final DetectionOutput out;
  final ({String type, double confidence}) prediction;
  final DateTime at;
  final double? lat, lng, acc;
  String lighting;
  _Pending(this.photoPath, this.out, this.prediction, this.at, this.lat,
      this.lng, this.acc, this.lighting);
}

class _FieldTestScreenState extends State<FieldTestScreen> {
  _Pending? _pending;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    evalStore.load();
  }

  Future<void> _takePhoto() async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.camera);
    } catch (e) {
      setState(() => _error = tr.cameraOpenFailed('$e'));
      return;
    }
    if (file == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _pending = null;
    });
    try {
      final at = DateTime.now();
      final bytes = await compressPhotoInBackground(await file.readAsBytes());
      final dir = Directory(
          '${(await getApplicationDocumentsDirectory()).path}/eval/photos');
      await dir.create(recursive: true);
      final path = '${dir.path}/ft_${at.millisecondsSinceEpoch}.jpg';
      await File(path).writeAsBytes(bytes, flush: true);
      final position = currentPosition(); // AI-র সাথে একসাথে
      final tflite = TFLiteService();
      await tflite.loadModel();
      final out = await tflite.detectImageBytes(Uint8List.fromList(bytes),
          threshold: _rawThreshold);
      if (out == null) throw StateError(tflite.loadError ?? tr.modelNotLoaded);
      final p = await position;
      if (!mounted) return;
      setState(() => _pending = _Pending(
          path,
          out,
          predictFromDetections(out.recognitions, kPhotoConfidenceThreshold),
          at,
          p?.latitude,
          p?.longitude,
          p?.accuracy,
          guessLighting(out.brightness, at)));
    } catch (e) {
      if (mounted) setState(() => _error = tr.aiFailed('$e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mark(String groundTruth) async {
    final p = _pending!;
    await evalStore.addFieldTest(FieldTestRecord(
      id: 'FT-${p.at.millisecondsSinceEpoch}',
      at: p.at,
      groundTruth: groundTruth,
      predicted: p.prediction.type,
      confidence: p.prediction.confidence,
      detections: [for (final r in p.out.recognitions) toAiDetection(r)],
      inferenceMs: p.out.inferenceMs,
      preprocessMs: p.out.preprocessMs,
      latitude: p.lat,
      longitude: p.lng,
      gpsAccuracy: p.acc,
      lighting: p.lighting,
      brightness: p.out.brightness,
      modelVersion: kModelVersion,
      delegate: TFLiteService().delegateName,
      threshold: kPhotoConfidenceThreshold,
      rawThreshold: _rawThreshold,
      photoPath: p.photoPath,
    ));
    if (!mounted) return;
    setState(() => _pending = null);
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr.ftSaved(num0(evalStore.fieldTests.length)))));
  }

  String _label(String type) =>
      type == 'none' ? tr.ftNone : HazardType.values.byName(type).label;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.fieldTestTitle),
      ),
      body: ListenableBuilder(
        listenable: evalStore,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(l.fieldTestIntro,
                style: TextStyle(color: pal.textMuted, fontSize: 14)),
            const SizedBox(height: 8),
            _summary(),
            const SizedBox(height: 12),
            if (_pending == null)
              ElevatedButton.icon(
                onPressed: _busy ? null : _takePhoto,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.camera_alt_rounded),
                label: Text(_busy ? l.ftAnalyzing : l.ftTakePhoto),
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: pal.accent,
                    foregroundColor: pal.onPrimary),
              )
            else
              _labelling(_pending!),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: TextStyle(color: pal.danger)),
              ),
            const SizedBox(height: 16),
            for (final r in evalStore.fieldTests.take(50)) _row(r),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    final tests = evalStore.fieldTests;
    if (tests.isEmpty) return const SizedBox.shrink();
    final correct = tests.where((r) => r.correct).length;
    final t = TimingSummary.of([for (final r in tests) r.inferenceMs])!;
    return Text(
        tr.ftSummary(
            num0(tests.length),
            num0((100 * correct / tests.length).round()),
            num0(t.average.round())),
        style: TextStyle(
            color: pal.text, fontSize: 15, fontWeight: FontWeight.bold));
  }

  Widget _labelling(_Pending p) {
    final l = context.l10n;
    final choices = [
      'none',
      for (final t in HazardType.values)
        if (t != HazardType.unknown) t.name
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(p.photoPath), height: 220, fit: BoxFit.cover),
      ),
      const SizedBox(height: 8),
      Text(
          l.ftAiSays(p.prediction.type == 'none'
              ? l.ftNone
              : '${_label(p.prediction.type)} ${num0((p.prediction.confidence * 100).round())}%'),
          style: TextStyle(color: pal.text, fontSize: 15)),
      Text(
          "${l.msValue(p.out.inferenceMs.toStringAsFixed(1))} · "
          "${p.acc == null ? l.noGpsThen : l.gpsAccLine(num0(p.acc!.round()))}",
          style: TextStyle(color: pal.textMuted, fontSize: 13)),
      const SizedBox(height: 8),
      Row(children: [
        Text("${l.ftLighting}: ",
            style: TextStyle(color: pal.textMuted, fontSize: 14)),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'day', label: Text(l.ftDay)),
            ButtonSegment(value: 'night', label: Text(l.ftNight)),
          ],
          selected: {p.lighting},
          onSelectionChanged: (s) => setState(() => p.lighting = s.first),
        ),
      ]),
      const SizedBox(height: 10),
      Text(l.ftWhatIsThere,
          style: TextStyle(
              color: pal.text, fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final c in choices)
          ElevatedButton(
            onPressed: () => _mark(c),
            style: ElevatedButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(_label(c)),
          ),
      ]),
    ]);
  }

  Widget _row(FieldTestRecord r) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
            r.correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: r.correct ? pal.success : pal.danger),
        title: Text("${_label(r.groundTruth)} → ${_label(r.predicted)}",
            style: TextStyle(color: pal.text, fontSize: 14)),
        subtitle: Text(
            "${dateFmt('dd MMM, HH:mm').format(r.at)} · ${r.lighting == 'day' ? tr.ftDay : tr.ftNight} · "
            "${tr.msValue(r.inferenceMs.toStringAsFixed(0))}",
            style: TextStyle(color: pal.textMuted, fontSize: 12)),
        trailing: IconButton(
          tooltip: tr.ftDelete,
          icon: Icon(Icons.delete_outline_rounded, color: pal.textMuted),
          onPressed: () => evalStore.removeFieldTest(r.id),
        ),
      );
}
