import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_constants.dart';
import '../models/recent_detection.dart';

/// ড্যাশক্যামের সাম্প্রতিক ডিটেকশন (রিপোর্ট নয়)। লোকালে Hive-এ, ছবি documents/recent_detections-এ;
/// রিস্টার্টে থাকে, kRecentDetectionRetention (৭ দিন) পরে নিজে মুছে যায়।
class RecentDetectionsStore extends ChangeNotifier {
  RecentDetectionsStore({this.photoDir, Box<Map>? box, String? docsPath})
      : _box = box,
        _docsPath = docsPath;

  static const boxName = 'recent_detections';
  static const _docsToken = '@docs';

  /// ছবির ফোল্ডার (null হলে ছবি সেভ হয় না — টেস্টে)।
  String? photoDir;
  Box<Map>? _box;
  String? _docsPath;
  final List<RecentDetection> _items = [];

  List<RecentDetection> get items => List.unmodifiable(_items);

  /// অ্যাপ চালুর সময়: Hive box খোলা, লোড ও পুরোনোগুলো মুছে ফেলা।
  Future<void> open() async {
    await Hive.initFlutter();
    final docs = (await getApplicationDocumentsDirectory()).path;
    _docsPath = docs;
    photoDir = '$docs/recent_detections';
    await Directory(photoDir!).create(recursive: true);
    _box = await Hive.openBox<Map>(boxName);
    _items
      ..clear()
      ..addAll(_box!.values.map((m) {
        final j = Map<String, dynamic>.from(m);
        final p = j['photoPath'] as String?;
        if (p != null && p.startsWith('$_docsToken/')) {
          j['photoPath'] = docs + p.substring(_docsToken.length);
        }
        return RecentDetection.fromJson(j);
      }))
      ..sort((a, b) => b.time.compareTo(a.time));
    await purgeExpired();
    notifyListeners();
  }

  /// নতুন ডিটেকশন যোগ; [jpeg] থাকলে ছবি সেভ।
  Future<RecentDetection> add(RecentDetection item, {Uint8List? jpeg}) async {
    final dir = photoDir;
    if (jpeg != null && dir != null) {
      final f = File('$dir/${item.id}.jpg');
      await f.writeAsBytes(jpeg, flush: true);
      item.photoPath = f.path;
    }
    _items.insert(0, item);
    await _save(item);
    await purgeExpired(notify: false);
    notifyListeners();
    return item;
  }

  Future<void> remove(String id) async {
    final i = _items.indexWhere((x) => x.id == id);
    if (i < 0) return;
    final item = _items.removeAt(i);
    await _deletePhoto(item);
    await _box?.delete(id);
    notifyListeners();
  }

  Future<void> clearAll() async {
    for (final item in _items) {
      await _deletePhoto(item);
    }
    _items.clear();
    await _box?.clear();
    notifyListeners();
  }

  /// kRecentDetectionRetention-এর চেয়ে পুরোনো সব মুছে ফেলা।
  Future<int> purgeExpired({DateTime? now, bool notify = true}) async {
    final cutoff = (now ?? DateTime.now()).subtract(kRecentDetectionRetention);
    final old = _items.where((x) => x.time.isBefore(cutoff)).toList();
    for (final item in old) {
      _items.remove(item);
      await _deletePhoto(item);
      await _box?.delete(item.id);
    }
    if (old.isNotEmpty && notify) notifyListeners();
    return old.length;
  }

  Future<void> _save(RecentDetection item) async {
    final box = _box;
    if (box == null) return;
    final j = item.toJson();
    final p = j['photoPath'] as String?, docs = _docsPath;
    if (p != null && docs != null && p.startsWith('$docs/')) {
      j['photoPath'] = _docsToken + p.substring(docs.length);
    }
    await box.put(item.id, j);
  }

  Future<void> _deletePhoto(RecentDetection item) async {
    final p = item.photoPath;
    if (p == null) return;
    try {
      final f = File(p);
      if (await f.exists()) await f.delete();
    } catch (e) {
      debugPrint("Couldn't delete recent-detection photo: $e");
    }
  }
}

/// অ্যাপ-জুড়ে একটি স্টোর; main() চালুর সময় খোলা হয়।
final RecentDetectionsStore recentDetections = RecentDetectionsStore();
