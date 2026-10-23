import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

/// অ্যাপের ভাষা: ফোনের ভাষা অনুযায়ী (ডিফল্ট), বাংলা বা ইংরেজি।
enum LanguageMode { system, bangla, english }

/// ব্যবহারকারীর সেটিং (ফোনে সংরক্ষিত): ভাষা, প্রথমবারের পরিচিতি, নোটিফিকেশন।
class AppSettings extends ChangeNotifier {
  static const _kLanguage = 'app_language',
      _kOnboarded = 'onboarding_done',
      _kConsentAt = 'privacy_consent_at',
      _kNotifyMine = 'notify_my_reports',
      _kNotifyNearby = 'notify_nearby',
      _kAiConsent = 'ai_training_consent',
      _kEvalTools = 'eval_tools_unlocked',
      _kTheme = 'theme_mode',
      _kBanglaDigits = 'bangla_digits';

  LanguageMode language = LanguageMode.system;

  /// থিম: ফোন অনুযায়ী (ডিফল্ট), হালকা বা গাঢ়।
  ThemeMode themeMode = ThemeMode.system;

  /// বাংলায় সংখ্যা বাংলা অঙ্কে (১২৩) দেখানো (ডিফল্ট হ্যাঁ)।
  bool banglaDigits = true;

  /// বাংলা ভাষা ও বাংলা অঙ্ক — সংখ্যা ও তারিখে বাংলা অঙ্ক ব্যবহার হবে কি না।
  bool get useBanglaDigits => isBangla && banglaDigits;
  bool onboardingDone = false;
  DateTime? consentAt;

  /// আমার রিপোর্টের status বদলালে নোটিফিকেশন (ডিফল্ট চালু)।
  bool notifyMyReports = true;

  /// কাছের রিপোর্ট নিশ্চিত/মেরামত হলে নোটিফিকেশন (ডিফল্ট বন্ধ)।
  bool notifyNearby = false;

  /// আমার রিপোর্টের ছবি দিয়ে AI উন্নত করা যাবে (ডিফল্ট না; প্রতিটি রিপোর্টে সংরক্ষিত)।
  bool aiTrainingConsent = false;

  /// সেটিংসে "সংস্করণ" ৭ বার চাপলে মূল্যায়নের টুল দেখা যায় (লুকানো)।
  bool evalToolsUnlocked = false;

  /// টেস্টে ফোনের ভাষা বদলাতে।
  @visibleForTesting
  Locale? systemLocaleOverride;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      language = LanguageMode.values
              .where((m) => m.name == p.getString(_kLanguage))
              .firstOrNull ??
          LanguageMode.system;
      onboardingDone = p.getBool(_kOnboarded) ?? false;
      consentAt = DateTime.tryParse(p.getString(_kConsentAt) ?? '');
      notifyMyReports = p.getBool(_kNotifyMine) ?? true;
      notifyNearby = p.getBool(_kNotifyNearby) ?? false;
      aiTrainingConsent = p.getBool(_kAiConsent) ?? false;
      evalToolsUnlocked = p.getBool(_kEvalTools) ?? false;
      themeMode = ThemeMode.values
              .where((m) => m.name == p.getString(_kTheme))
              .firstOrNull ??
          ThemeMode.system;
      banglaDigits = p.getBool(_kBanglaDigits) ?? true;
    } catch (e) {
      debugPrint("Settings load failed: $e");
    }
    notifyListeners();
  }

  /// এখন কোন ভাষা (system হলে ফোনের ভাষা বাংলা কি না দেখে)।
  Locale get locale => switch (language) {
        LanguageMode.bangla => const Locale('bn'),
        LanguageMode.english => const Locale('en'),
        LanguageMode.system =>
          (systemLocaleOverride ?? PlatformDispatcher.instance.locale)
                      .languageCode ==
                  'bn'
              ? const Locale('bn')
              : const Locale('en'),
      };

  bool get isBangla => locale.languageCode == 'bn';

  Future<void> setLanguage(LanguageMode mode) async {
    language = mode;
    notifyListeners();
    await _save((p) => p.setString(_kLanguage, mode.name));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _save((p) => p.setString(_kTheme, mode.name));
  }

  Future<void> setBanglaDigits(bool on) async {
    banglaDigits = on;
    notifyListeners();
    await _save((p) => p.setBool(_kBanglaDigits, on));
  }

  Future<void> completeOnboarding() async {
    onboardingDone = true;
    consentAt = DateTime.now();
    notifyListeners();
    await _save((p) async {
      await p.setBool(_kOnboarded, true);
      await p.setString(_kConsentAt, consentAt!.toIso8601String());
    });
  }

  /// "পরিচিতি আবার দেখুন" (সম্মতি আবার নিতে হয়)।
  Future<void> resetOnboarding() async {
    onboardingDone = false;
    notifyListeners();
    await _save((p) => p.setBool(_kOnboarded, false));
  }

  Future<void> setNotifyMyReports(bool on) async {
    notifyMyReports = on;
    notifyListeners();
    await _save((p) => p.setBool(_kNotifyMine, on));
  }

  Future<void> setNotifyNearby(bool on) async {
    notifyNearby = on;
    notifyListeners();
    await _save((p) => p.setBool(_kNotifyNearby, on));
  }

  Future<void> unlockEvalTools() async {
    evalToolsUnlocked = true;
    notifyListeners();
    await _save((p) => p.setBool(_kEvalTools, true));
  }

  Future<void> setAiTrainingConsent(bool on) async {
    aiTrainingConsent = on;
    notifyListeners();
    await _save((p) => p.setBool(_kAiConsent, on));
  }

  /// "আমার তথ্য মুছুন": এই ফোনের সব সেটিং মুছে নতুনের মতো (ভাষা ছাড়া)।
  Future<void> resetForDeletedAccount() async {
    final keepLanguage = language, keepTheme = themeMode;
    await _save((p) => p.clear());
    language = keepLanguage;
    themeMode = keepTheme;
    banglaDigits = true;
    onboardingDone = false;
    consentAt = null;
    notifyMyReports = true;
    notifyNearby = false;
    aiTrainingConsent = false;
    await _save((p) async {
      await p.setString(_kLanguage, keepLanguage.name);
      await p.setString(_kTheme, keepTheme.name);
    });
    notifyListeners();
  }

  Future<void> _save(Future<void> Function(SharedPreferences) write) async {
    try {
      await write(await SharedPreferences.getInstance());
    } catch (e) {
      debugPrint("Settings save failed: $e");
    }
  }
}

final AppSettings appSettings = AppSettings();
