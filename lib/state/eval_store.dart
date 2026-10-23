import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../services/evaluation.dart';

/// মূল্যায়নের তথ্য — শুধু এই ফোনে (documents/eval/*.json), CSV হিসেবে শেয়ার করা যায়।
class EvalStore extends ChangeNotifier {
  EvalStore({this.directory});

  /// টেস্টে নির্দিষ্ট ফোল্ডার; নইলে documents/eval।
  String? directory;

  final List<FieldTestRecord> fieldTests = [];
  final List<BenchmarkRecord> benchmarks = [];
  final List<SusResponse> sus = [];
  bool _loaded = false;

  Future<Directory> _dir() async {
    final d = Directory(
        directory ?? '${(await getApplicationDocumentsDirectory()).path}/eval');
    await d.create(recursive: true);
    return d;
  }

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final d = await _dir();
      List read(String f) {
        final file = File('${d.path}/$f');
        return file.existsSync()
            ? jsonDecode(file.readAsStringSync()) as List
            : [];
      }

      fieldTests
        ..clear()
        ..addAll(read('field_tests.json')
            .map((j) => FieldTestRecord.fromJson(j as Map)));
      benchmarks
        ..clear()
        ..addAll(read('benchmarks.json')
            .map((j) => BenchmarkRecord.fromJson(j as Map)));
      sus
        ..clear()
        ..addAll(read('sus.json').map((j) => SusResponse.fromJson(j as Map)));
    } catch (e) {
      debugPrint("⚠️ Evaluation data load failed: $e");
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final d = await _dir();
    Future<void> write(String f, List<Object?> items) =>
        File('${d.path}/$f').writeAsString(jsonEncode(items), flush: true);
    await write('field_tests.json', [for (final r in fieldTests) r.toJson()]);
    await write('benchmarks.json', [for (final r in benchmarks) r.toJson()]);
    await write('sus.json', [for (final r in sus) r.toJson()]);
  }

  Future<void> addFieldTest(FieldTestRecord r) async {
    fieldTests.insert(0, r);
    notifyListeners();
    await _save();
  }

  Future<void> removeFieldTest(String id) async {
    final r = fieldTests.where((x) => x.id == id).firstOrNull;
    fieldTests.removeWhere((x) => x.id == id);
    final p = r?.photoPath;
    if (p != null) {
      try {
        File(p).deleteSync();
      } catch (_) {}
    }
    notifyListeners();
    await _save();
  }

  Future<void> addBenchmark(BenchmarkRecord r) async {
    benchmarks.insert(0, r);
    notifyListeners();
    await _save();
  }

  Future<void> addSus(SusResponse r) async {
    sus.insert(0, r);
    notifyListeners();
    await _save();
  }

  /// পরের অংশগ্রহণকারীর নাম: P01, P02…
  String nextParticipant() => 'P${(sus.length + 1).toString().padLeft(2, '0')}';

  String fieldTestCsv() => toCsv(
      FieldTestRecord.csvHeader, fieldTests.reversed.map((r) => r.toCsvRow()));
  String benchmarkCsv() => toCsv(
      BenchmarkRecord.csvHeader, benchmarks.reversed.map((r) => r.toCsvRow()));
  String susCsv() =>
      toCsv(SusResponse.csvHeader, sus.reversed.map((r) => r.toCsvRow()));

  /// CSV ফাইল বানিয়ে শেয়ার শিট খোলা।
  Future<void> shareCsv(String name, String csv) async {
    final stamp =
        DateTime.now().toIso8601String().substring(0, 16).replaceAll(':', '');
    final file =
        File('${(await getTemporaryDirectory()).path}/${name}_$stamp.csv');
    await file.writeAsString(csv, flush: true);
    await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')], subject: name));
  }
}

final EvalStore evalStore = EvalStore();
