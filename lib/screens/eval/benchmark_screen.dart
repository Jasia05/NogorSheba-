import 'dart:io';

import 'package:battery_plus/battery_plus.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_constants.dart';
import '../../l10n/l10n.dart';
import '../../services/evaluation.dart';
import '../../services/tflite_service.dart';
import '../../state/eval_store.dart';
import '../live_dashcam_screen.dart';
import '../../config/app_theme.dart';

const int _benchFrames = 100;
const int _warmUpFrames = 5;
const Duration _batteryTestLength = Duration(minutes: 5);

/// পারফরম্যান্স বেঞ্চমার্ক: ১০০ ফ্রেমে মডেলের গতি, এবং ৫ মিনিটের ড্যাশক্যাম সেশনে ব্যাটারি।
class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const BenchmarkScreen()));

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen> {
  int? _done; // চলাকালীন কয়টি হয়েছে
  String? _error;

  @override
  void initState() {
    super.initState();
    evalStore.load();
  }

  static String _device() =>
      '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';

  Future<void> _runFrames() async {
    setState(() {
      _done = 0;
      _error = null;
    });
    try {
      final tflite = TFLiteService();
      await tflite.loadModel();
      if (!tflite.isModelLoaded) {
        throw StateError(tflite.loadError ?? tr.modelNotLoaded);
      }
      final bytes =
          (await rootBundle.load(kSelfTestImageAsset)).buffer.asUint8List();
      final frame = await tflite.decodeImageForModel(bytes);
      if (frame == null) throw StateError(tr.modelNotLoaded);
      final ms = <double>[];
      for (var i = 0; i < _warmUpFrames + _benchFrames; i++) {
        final out = await tflite.detectFrame(frame, skipUnusableFrames: false);
        if (out != null && i >= _warmUpFrames) ms.add(out.inferenceMs);
        if (mounted && i % 5 == 0) {
          setState(() => _done = (i - _warmUpFrames).clamp(0, _benchFrames));
        }
      }
      final t = TimingSummary.of(ms)!;
      await evalStore.addBenchmark(BenchmarkRecord(
        at: DateTime.now(),
        kind: 'frames',
        runs: t.count,
        avgMs: t.average,
        minMs: t.min,
        maxMs: t.max,
        p95Ms: t.p95,
        fps: t.fps,
        delegate: tflite.delegateName,
        modelVersion: kModelVersion,
        device: _device(),
      ));
    } catch (e) {
      _error = tr.aiCouldntMeasure('$e');
    }
    if (mounted) setState(() => _done = null);
  }

  Future<void> _runBattery() async {
    try {
      final state = await Battery().batteryState;
      if (state == BatteryState.charging || state == BatteryState.full) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr.benchCharging)));
      }
    } catch (_) {}
    final cameras = await availableCameras();
    if (!mounted) return;
    await Navigator.of(context).push<BenchmarkRecord>(MaterialPageRoute(
        builder: (_) => LiveDashcamScreen(
            cameras: cameras, batteryTest: _batteryTestLength)));
    if (mounted) setState(() {});
  }

  String _ms(double v) => num0(v.round());

  String _describe(BenchmarkRecord r) => r.kind == 'frames'
      ? tr.benchResult(_ms(r.avgMs), _ms(r.minMs), _ms(r.maxMs), _ms(r.p95Ms),
          num0(r.fps.round()), r.delegate)
      : tr.benchBatteryResult(
          r.batteryStart == null ? '?' : num0(r.batteryStart!),
          r.batteryEnd == null ? '?' : num0(r.batteryEnd!),
          (r.minutes ?? 0).toStringAsFixed(1),
          r.batteryPerHour == null ? '?' : num0(r.batteryPerHour!.round()),
          _ms(r.avgMs),
          r.fps.toStringAsFixed(1));

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final mins = num0(_batteryTestLength.inMinutes);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.benchTitle),
      ),
      body: ListenableBuilder(
        listenable: evalStore,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _card(
              l.benchFramesTitle(num0(_benchFrames)),
              l.benchFramesBody(num0(_benchFrames), num0(_warmUpFrames)),
              _done == null
                  ? l.benchRun
                  : l.benchRunning(num0(_done!), num0(_benchFrames)),
              _done == null ? _runFrames : null,
            ),
            _card(l.benchBatteryTitle(mins), l.benchBatteryBody(mins),
                l.benchStart, _done == null ? _runBattery : null),
            if (_error != null)
              Text(_error!, style: TextStyle(color: pal.danger)),
            const SizedBox(height: 8),
            if (evalStore.benchmarks.isNotEmpty)
              Text(l.benchHistory,
                  style: TextStyle(
                      color: pal.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            for (final r in evalStore.benchmarks.take(30))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                    r.kind == 'frames'
                        ? Icons.speed_rounded
                        : Icons.battery_std_rounded,
                    color: pal.accent),
                title: Text(_describe(r),
                    style: TextStyle(color: pal.text, fontSize: 14)),
                subtitle: Text(
                    "${dateFmt('dd MMM, HH:mm').format(r.at)} · ${r.device}",
                    style: TextStyle(color: pal.textMuted, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(
          String title, String body, String button, VoidCallback? onPressed) =>
      Card(
        color: pal.surface,
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title,
                style: TextStyle(
                    color: pal.text,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(body, style: TextStyle(color: pal.textMuted, fontSize: 14)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: pal.accent,
                  foregroundColor: pal.onPrimary),
              child: Text(button),
            ),
          ]),
        ),
      );
}
