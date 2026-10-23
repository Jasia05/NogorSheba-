import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';

/// স্ক্রিনে কী দেখানো হবে তার একমাত্র উৎস (ড্যাশক্যাম)।
///
/// - বক্স সবসময় শুধু শেষ ফ্রেমের ফলাফল: প্রতিটি প্রসেস করা ফ্রেম (খালি, অন্ধকার
///   বলে বাদ, বা error হলেও) [showFrame] ডাকে, তাই পুরোনো বক্স থেকে যায় না।
/// - [staleAfter]-এর মধ্যে নতুন ফলাফল না এলে (স্ট্রিম থেমে গেলে) বক্স মুছে যায়।
/// - সতর্কতা কার্ড শেষ confirmed ডিটেকশনের পরে [alertHold] পর্যন্ত থাকে, তারপর লুকায়।
///   Confirmation (৪/৬ ফ্রেম) শুধু কার্ড/অ্যালার্ট/সেভ নিয়ন্ত্রণ করে, বক্স নয়।
class DetectionDisplay<D> extends ChangeNotifier {
  DetectionDisplay({
    this.staleAfter = kStaleResultTimeout,
    this.alertHold = kAlertCardHold,
  });

  final Duration staleAfter;
  final Duration alertHold;

  List<D> _boxes = const [];
  D? _alert;
  Timer? _staleTimer;
  Timer? _alertTimer;
  int _frameCount = 0;
  DateTime? _lastFrameAt;
  bool _disposed = false;
  DateTime? _lastBoxAt;

  /// বক্স থাকা → না থাকায় বদলালে একবার লগ (কত দ্রুত মুছল দেখতে)।
  void _logCleared(String why) {
    final since = _lastBoxAt;
    if (_boxes.isEmpty || since == null) return;
    debugPrint("🔲 Boxes cleared ($why) "
        "${DateTime.now().difference(since).inMilliseconds} ms after last box");
  }

  List<D> get boxes => _boxes;

  /// দেখানোর মতো সতর্কতা (শেষ confirmed ডিটেকশন, [alertHold] পর্যন্ত)।
  D? get alert => _alert;
  int get frameCount => _frameCount;
  DateTime? get lastFrameAt => _lastFrameAt;

  /// একটি ফ্রেমের ফলাফল। [boxes] খালি হলে বক্স মুছে যায়।
  /// [confirmedAlert] থাকলে সতর্কতা কার্ড দেখায়/হালনাগাদ করে এবং hold টাইমার রিসেট।
  void showFrame(List<D> boxes, {D? confirmedAlert}) {
    if (_disposed) return;
    if (boxes.isEmpty) _logCleared("empty frame");
    if (boxes.isNotEmpty) _lastBoxAt = DateTime.now();
    _boxes = List.unmodifiable(boxes);
    _frameCount++;
    _lastFrameAt = DateTime.now();

    _staleTimer?.cancel();
    _staleTimer = Timer(staleAfter, () {
      if (_disposed || _boxes.isEmpty) return;
      _logCleared("no result for ${staleAfter.inMilliseconds} ms");
      _boxes = const [];
      notifyListeners();
    });

    if (confirmedAlert != null) {
      _alert = confirmedAlert;
      _alertTimer?.cancel();
      _alertTimer = Timer(alertHold, () {
        if (_disposed) return;
        _alert = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  /// সব মুছে ফেলা (যেমন মডেল/ক্যামেরা বন্ধ হলে)।
  void clear() {
    if (_disposed) return;
    _staleTimer?.cancel();
    _alertTimer?.cancel();
    _boxes = const [];
    _alert = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _staleTimer?.cancel();
    _alertTimer?.cancel();
    super.dispose();
  }
}
