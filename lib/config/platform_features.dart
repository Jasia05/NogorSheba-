import 'package:flutter/foundation.dart';

/// কোন ফিচার এই ডিভাইসে চলে।
///
/// ফোন (Android/iOS): সব। ডেস্কটপ (macOS ইত্যাদি) ও ওয়েব: লগইন, ম্যাপ,
/// আমার অভিযোগ ও officer ড্যাশবোর্ড চলে; ক্যামেরা, ড্যাশক্যাম, যাত্রা মোড ও
/// ফোনের ভেতরের AI (TFLite, ML Kit মুখ ঝাপসা) শুধু ফোনে — এগুলোর প্লাগইন
/// ডেস্কটপে নেই বা ল্যাপটপে অর্থহীন।
abstract final class PlatformFeatures {
  /// ফোনের ক্যামেরা, GPS-এ চলার সতর্কতা ও ফোনের AI আছে।
  static bool get isPhone =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// ছবি তোলা (রিপোর্ট, মেরামতের প্রমাণ, "ঠিক হয়নি" ছবি)।
  static bool get camera => isPhone;

  /// লাইভ ড্যাশক্যাম ডিটেকশন।
  static bool get dashcam => isPhone;

  /// যাত্রা মোড (চলার পথে GPS সতর্কতা)।
  static bool get rideMode => isPhone;

  /// ফোনের ভেতরে AI: হ্যাজার্ড ডিটেকশন (TFLite) ও মুখ ঝাপসা (ML Kit)।
  static bool get onDeviceAi => isPhone;
}
