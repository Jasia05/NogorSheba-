import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';

/// সার্ভারের সাথে যুক্ত না হওয়ার কারণ।
enum BackendProblem {
  /// ডিভাইসে ইন্টারনেট নেই।
  noInternet,

  /// এই প্ল্যাটফর্মে Firebase সেটআপ নেই (firebase_options.dart / প্লাগইন)।
  notConfigured,

  /// ইন্টারনেট আছে, কিন্তু Firebase সাড়া দিচ্ছে না বা ভুল উত্তর দিচ্ছে।
  server,
}

/// Firebase-এর সাথে সংযোগ: অবস্থা, ব্যর্থতার কারণ, আর "আবার চেষ্টা করুন"।
///
/// অ্যাপ চালুর সময় [connect] চলে; ব্যর্থ হলে লগইন স্ক্রিন কারণসহ বার্তা ও
/// "আবার চেষ্টা করুন" বোতাম দেখায় — অ্যাপ বন্ধ করে চালু করতে হয় না।
class BackendConnection extends ChangeNotifier {
  BackendConnection({Future<bool> Function()? hasInternet})
      : _hasInternet = hasInternet ?? _dnsCheck;

  /// আসল সংযোগের কাজ (main.dart-এ Firebase init)। ব্যর্থ হলে ছোড়ে।
  Future<void> Function()? connector;

  final Future<bool> Function() _hasInternet;

  bool _connected = false, _connecting = false;
  BackendProblem? _problem;
  String? _detail;

  bool get connected => _connected;
  bool get connecting => _connecting;
  BackendProblem? get problem => _problem;

  /// কারিগরি বিবরণ (আসল error) — "বিস্তারিত"-এ ও লগে।
  String? get detail => _detail;

  /// কারণ অনুযায়ী ব্যবহারকারীর জন্য বার্তা।
  String get message => switch (_problem) {
        BackendProblem.noInternet => tr.backendNoInternet,
        BackendProblem.notConfigured =>
          tr.backendNotConfigured(defaultTargetPlatform.name),
        BackendProblem.server => tr.backendServer,
        null => tr.backendConnecting,
      };

  /// সংযোগ (আবার) চেষ্টা; সফল হলে true। একসাথে দুবার চলে না।
  Future<bool> connect() async {
    final run = connector;
    if (_connected || _connecting || run == null) return _connected;
    _connecting = true;
    notifyListeners();
    try {
      await run();
      _connected = true;
      _problem = null;
      _detail = null;
      debugPrint('✅ Firebase connected ($defaultTargetPlatform)');
    } catch (e, st) {
      _problem = await classify(e, _hasInternet);
      _detail = '$e';
      debugPrint('⚠️ Firebase unavailable [${_problem!.name}] '
          'on $defaultTargetPlatform: $e');
      if (_problem != BackendProblem.noInternet) debugPrint('$st');
    } finally {
      _connecting = false;
      notifyListeners();
    }
    return _connected;
  }

  /// ব্যর্থতার কারণ: সেটআপের ভুল আগে চেনা যায়; বাকিগুলোতে ইন্টারনেট আছে কি না দেখে
  /// "ইন্টারনেট নেই" বনাম "সার্ভারের সমস্যা"।
  @visibleForTesting
  static Future<BackendProblem> classify(
      Object e, Future<bool> Function() hasInternet) async {
    final text = '$e'.toLowerCase();
    final config = e is UnsupportedError ||
        e is MissingPluginException ||
        text.contains('not been configured') ||
        text.contains('no firebase app') ||
        text.contains('googleservice-info') ||
        text.contains('api key') ||
        text.contains('api-key') ||
        text.contains('keychain');
    if (config) return BackendProblem.notConfigured;
    bool online;
    try {
      online = await hasInternet();
    } catch (_) {
      online = false;
    }
    return online ? BackendProblem.server : BackendProblem.noInternet;
  }

  /// Firebase-এর সার্ভারের নাম খোঁজা যায় কি না (৫ সেকেন্ডে)।
  static Future<bool> _dnsCheck() async {
    try {
      final r = await InternetAddress.lookup('firestore.googleapis.com')
          .timeout(const Duration(seconds: 5));
      return r.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  void resetForTest() {
    _connected = false;
    _connecting = false;
    _problem = null;
    _detail = null;
    connector = null;
  }
}

final BackendConnection backendConnection = BackendConnection();
