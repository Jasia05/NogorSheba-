import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../models/hazard_model.dart';

/// HazardStore-এর স্থায়ী সংরক্ষণ। ব্যাকএন্ড বদলাতে চাইলে এটা আলাদা করে implement করুন।
abstract class HazardPersistence {
  Future<List<HazardReport>> loadAll();
  Future<void> saveAll(Iterable<HazardReport> reports);
  Future<void> deleteAll(Iterable<String> ids);

  /// ডিস্ক থেকে একটি রিপোর্ট আবার পড়া (সেভ যাচাই করতে)।
  Future<HazardReport?> loadOne(String id);
}

/// Hive box: key = রিপোর্ট id, value = JSON map। অফলাইনে কাজ করে, রিস্টার্টে থাকে।
///
/// ছবির path documents ফোল্ডারের সাপেক্ষে (`@docs/…`) রাখা হয়, কারণ iOS-এ
/// অ্যাপ আপডেটের পর documents ফোল্ডারের absolute path বদলে যায়।
class HiveHazardPersistence implements HazardPersistence {
  static const boxName = 'hazard_reports';
  static const _docsToken = '@docs';
  static const _pathFields = [
    'photoPath',
    'afterRepairPhotoPath',
    'reopenPhotoPath',
    'photoOriginalPath',
  ];

  final Box<Map> _box;
  final String _docsPath;

  HiveHazardPersistence._(this._box, this._docsPath);

  static Future<HiveHazardPersistence> open() async {
    await Hive.initFlutter();
    final docs = await getApplicationDocumentsDirectory();
    return HiveHazardPersistence._(await Hive.openBox<Map>(boxName), docs.path);
  }

  /// নির্দিষ্ট ফোল্ডারে খোলা (টেস্টের জন্য; path_provider লাগে না)।
  static Future<HiveHazardPersistence> openAt(
      String hiveDir, String docsPath) async {
    Hive.init(hiveDir);
    return HiveHazardPersistence._(await Hive.openBox<Map>(boxName), docsPath);
  }

  @override
  Future<List<HazardReport>> loadAll() async {
    final reports = <HazardReport>[];
    for (final key in _box.keys) {
      try {
        final json = Map<String, dynamic>.from(_box.get(key)!);
        for (final f in _pathFields) {
          final v = json[f] as String?;
          if (v != null && v.startsWith('$_docsToken/')) {
            json[f] = _docsPath + v.substring(_docsToken.length);
          }
        }
        reports.add(HazardReport.fromJson(json));
      } catch (e) {
        debugPrint("⚠️ Skipping unreadable stored report $key: $e");
      }
    }
    return reports;
  }

  @override
  Future<void> saveAll(Iterable<HazardReport> reports) => _box.putAll({
        for (final r in reports) r.id: _toStored(r.toJson()),
      });

  @override
  Future<void> deleteAll(Iterable<String> ids) => _box.deleteAll(ids);

  @override
  Future<HazardReport?> loadOne(String id) async {
    final raw = _box.get(id);
    if (raw == null) return null;
    return HazardReport.fromJson(Map<String, dynamic>.from(raw));
  }

  Map<String, dynamic> _toStored(Map<String, dynamic> json) {
    for (final f in _pathFields) {
      final v = json[f] as String?;
      if (v != null && v.startsWith('$_docsPath/')) {
        json[f] = _docsToken + v.substring(_docsPath.length);
      }
    }
    return json;
  }
}
