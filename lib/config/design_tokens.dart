import 'package:flutter/widgets.dart';

/// ডিজাইন সিস্টেমের মাপ: ফাঁকা জায়গা, কোণের বাঁক, ছোঁয়ার মাপ ও লেখার মাপ।
/// নতুন UI-তে সরাসরি সংখ্যার বদলে এগুলো ব্যবহার করুন।

/// বাংলা ও ইংরেজি — দুই লিপির জন্য একটি ফন্ট (assets/fonts, SIL OFL)।
const String kFontFamily = 'HindSiliguri';

/// ফাঁকা জায়গা (dp) — ৪-এর গুণিতক।
abstract final class Space {
  static const double xxs = 2, xs = 4, sm = 8, md = 12, lg = 16, xl = 24;
  static const double xxl = 32, xxxl = 48;

  /// পাতার দুই পাশের ফাঁকা।
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);
}

/// কোণের বাঁক।
abstract final class Radii {
  static const double sm = 8, md = 12, lg = 16, xl = 24, pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm)),
      mdAll = BorderRadius.all(Radius.circular(md)),
      lgAll = BorderRadius.all(Radius.circular(lg)),
      xlAll = BorderRadius.all(Radius.circular(xl)),
      pillAll = BorderRadius.all(Radius.circular(pill));
}

/// ছোঁয়ার জায়গা ও আইকনের মাপ।
abstract final class Sizes {
  /// সব বোতাম/ছোঁয়ার জায়গা অন্তত এত বড় (Material ও WCAG নির্দেশিকা)।
  static const double minTap = 48;

  /// প্রধান বড় বোতাম (জমা দিন, রিপোর্ট)।
  static const double largeButton = 56;

  static const double iconSm = 18, icon = 24, iconLg = 32, iconXl = 48;

  /// রিপোর্ট কার্ডের ছবি।
  static const double thumb = 72;
}

/// লেখার মাপ (sp)। মূল লেখা কখনো ১৬-র কম নয়; বাংলার যুক্তাক্ষরের জন্য লাইনের উচ্চতা বেশি।
abstract final class TypeScale {
  static const double display = 32, headline = 24, titleLg = 22;
  static const double title = 18, titleSm = 16;
  static const double bodyLg = 18, body = 16;
  static const double label = 16, labelSm = 15, caption = 14;

  /// মূল লেখার লাইনের উচ্চতা (বাংলায় মাত্রা ও কার-চিহ্নের জায়গা)।
  static const double bodyHeight = 1.45, titleHeight = 1.3;
}
