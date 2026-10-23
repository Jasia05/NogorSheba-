import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../state/app_settings.dart';
import 'app_localizations.dart';
import 'latin_digits.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// এই স্ক্রিনের ভাষার লেখা।
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// বাংলা অঙ্ক → 0-9।
String latinDigits(String s) => s.replaceAllMapped(
    RegExp('[০-৯]'), (m) => '${m[0]!.codeUnitAt(0) - 0x09E6}');

/// [locale]-এর লেখা; বাংলায় "বাংলা অঙ্ক" বন্ধ থাকলে সংখ্যা 0-9-এ।
AppLocalizations localizationsFor(Locale locale) {
  final base = lookupAppLocalizations(locale);
  return locale.languageCode == 'bn' && !appSettings.banglaDigits
      ? LatinDigitsLocalizations(base)
      : base;
}

/// BuildContext ছাড়া (সার্ভিস, মডেল) বর্তমান ভাষার লেখা। ভাষা বদলালে পুরো UI আবার
/// আঁকা হয় (main.dart), তাই এটাও সবসময় সঠিক।
AppLocalizations get tr => localizationsFor(appSettings.locale);

/// অ্যাপের localization delegate: অঙ্কের সেটিং অনুযায়ী লেখা দেয়।
class AppL10nDelegate extends LocalizationsDelegate<AppLocalizations> {
  const AppL10nDelegate(this.banglaDigits);

  /// সেটিং বদলালে নতুন delegate → আবার লোড।
  final bool banglaDigits;

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(localizationsFor(locale));

  @override
  bool shouldReload(AppL10nDelegate old) => old.banglaDigits != banglaDigits;
}

/// বর্তমান ভাষায় তারিখ/সময় (বাংলায় বাংলা মাস; অঙ্ক সেটিং অনুযায়ী)।
LocalDateFormat dateFmt(String pattern) =>
    LocalDateFormat(DateFormat(pattern, appSettings.locale.languageCode));

class LocalDateFormat {
  final DateFormat _f;
  const LocalDateFormat(this._f);
  String format(DateTime d) {
    final s = _f.format(d);
    return appSettings.useBanglaDigits ? s : latinDigits(s);
  }
}

/// বর্তমান ভাষায় পূর্ণসংখ্যা (বাংলায়, সেটিং চালু থাকলে বাংলা অঙ্ক), হাজারের কমা ছাড়া।
String num0(num n) =>
    NumberFormat('0', appSettings.useBanglaDigits ? 'bn' : 'en').format(n);
