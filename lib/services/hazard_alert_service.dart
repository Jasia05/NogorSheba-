import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vibration/vibration.dart';

import '../config/app_constants.dart';
import '../models/hazard_model.dart';
import '../state/app_settings.dart';
import 'hazard_confirmation.dart';

enum VoiceLanguage { bangla, english }

extension VoiceLanguageInfo on VoiceLanguage {
  String get locale => switch (this) {
        VoiceLanguage.bangla => kBanglaVoiceLocale,
        VoiceLanguage.english => kEnglishVoiceLocale,
      };

  String get shortLabel => switch (this) {
        VoiceLanguage.bangla => "বাং",
        VoiceLanguage.english => "EN",
      };

  String warningFor(HazardType type) => switch (this) {
        VoiceLanguage.bangla => switch (type) {
            HazardType.openManhole => "সামনে খোলা ম্যানহোল",
            HazardType.severePothole => "সামনে বড় গর্ত",
            HazardType.waterloggedRoad => "সামনে জলাবদ্ধতা",
            HazardType.roadCrack => "সামনে রাস্তায় ফাটল",
            HazardType.unknown => "সামনে বিপদ",
          },
        VoiceLanguage.english => switch (type) {
            HazardType.openManhole => "Open manhole ahead",
            HazardType.severePothole => "Large pothole ahead",
            HazardType.waterloggedRoad => "Waterlogging ahead",
            HazardType.roadCrack => "Road crack ahead",
            HazardType.unknown => "Hazard ahead",
          },
      };
}

/// উচ্চ-ঝুঁকির confirmed হ্যাজার্ডে শব্দ, কম্পন ও ভয়েস সতর্কতা (সম্পূর্ণ অফলাইন)।
/// Mute করলে শব্দ ও ভয়েস বন্ধ হয়; কম্পন চালু থাকে।
/// ভয়েস: অ্যাপের ভাষা অনুযায়ী (সেটিংস); ফোনে বাংলা ভয়েস না থাকলে ইংরেজি।
class HazardAlertService {
  final AudioPlayer _player = AudioPlayer(playerId: 'hazard-alert');
  final FlutterTts _tts = FlutterTts();
  final AlertCooldown _cooldown = AlertCooldown();
  bool muted = false;
  bool _ready = false;

  /// কোন ভাষায় বলতে চাই — শুরুতে অ্যাপের ভাষা; ড্যাশক্যামের ভয়েস বাটন শুধু এই
  /// সেশনের জন্য বদলায় (সংরক্ষিত হয় না)।
  VoiceLanguage preferredLanguage =
      appSettings.isBangla ? VoiceLanguage.bangla : VoiceLanguage.english;

  /// আসলে যে ভাষায় বলা হচ্ছে (বাংলা ভয়েস না থাকলে ইংরেজি)।
  VoiceLanguage activeLanguage = VoiceLanguage.english;

  bool get isUsingFallbackVoice => preferredLanguage != activeLanguage;

  Future<void> init() async {
    try {
      // গান/ন্যাভিগেশন বাজলে সেটাকে কমিয়ে (duck) সতর্কতা শোনানো
      await _player.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.duckOthers,
      ).build());
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setSource(AssetSource('sounds/hazard_alert.wav'));
    } catch (e) {
      debugPrint("⚠️ Alert sound init failed: $e");
    }
    if (kSpokenAlertsEnabled) {
      try {
        await _tts.setSpeechRate(kSpeechRate);
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await _tts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.playback,
            [
              IosTextToSpeechAudioCategoryOptions.duckOthers,
              IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            ],
          );
        }
        await _applyLanguage();
      } catch (e) {
        debugPrint("⚠️ TTS init failed: $e");
      }
    }
    _ready = true;
  }

  /// এই সেশনের জন্য ভাষা বদলানো (অ্যাপের ভাষা অপরিবর্তিত)। ফলাফলে আসল ভাষা।
  Future<VoiceLanguage> setPreferredLanguage(VoiceLanguage language) async {
    preferredLanguage = language;
    await _applyLanguage();
    return activeLanguage;
  }

  Future<void> _applyLanguage() async {
    activeLanguage = await _isVoiceAvailable(preferredLanguage.locale)
        ? preferredLanguage
        : VoiceLanguage.english;
    await _tts.setLanguage(activeLanguage.locale);
    debugPrint("🗣 Voice alerts: ${activeLanguage.locale}"
        "${isUsingFallbackVoice ? ' (${preferredLanguage.locale} voice not installed)' : ''}");
  }

  /// ভয়েস অফলাইনে ব্যবহারযোগ্য কি না (Android-এ ভয়েস ডেটা ইনস্টল থাকা দরকার)।
  Future<bool> _isVoiceAvailable(String locale) async {
    try {
      if (await _tts.isLanguageAvailable(locale) != true) return false;
      if (defaultTargetPlatform == TargetPlatform.android) {
        return await _tts.isLanguageInstalled(locale) == true;
      }
      return true;
    } catch (e) {
      debugPrint("Voice availability check failed for $locale: $e");
      return false;
    }
  }

  /// Confirmed হ্যাজার্ডে ডাকুন। উচ্চ ঝুঁকি ও cooldown পার হলে অ্যালার্ট দিয়ে true ফেরত দেয়।
  bool onConfirmedHazard(HazardType type, int severity) {
    if (!_ready || !isHighRiskHazard(type, severity)) return false;
    if (!_cooldown.tryAcquire(type, DateTime.now())) return false;
    _fire(type);
    return true;
  }

  /// Ride mode: যেকোনো বার্তা (cooldown ছাড়া; কল করা দিক একবারই ডাকে)।
  /// [phrase] ভাষা অনুযায়ী বার্তা দেয় (বাংলা ভয়েস না থাকলে ইংরেজি)।
  Future<void> announce(String Function(VoiceLanguage) phrase) async {
    if (!_ready) return;
    await _fireText(phrase(activeLanguage));
  }

  Future<void> _fire(HazardType type) =>
      _fireText(activeLanguage.warningFor(type));

  Future<void> _fireText(String text) async {
    try {
      if (await Vibration.hasVibrator()) {
        await Vibration.vibrate(pattern: kAlertVibrationPattern);
      }
    } catch (e) {
      debugPrint("Vibration error: $e");
    }
    if (muted) return;
    try {
      await _player.stop();
      await _player.resume();
    } catch (e) {
      debugPrint("Alert sound error: $e");
    }
    if (kSpokenAlertsEnabled) {
      // বিপ শেষ হওয়ার পর কথা
      await Future.delayed(const Duration(milliseconds: 800));
      if (muted) return;
      try {
        await _tts.speak(text);
      } catch (e) {
        debugPrint("TTS error: $e");
      }
    }
  }

  Future<void> dispose() async {
    try {
      await _tts.stop();
    } catch (_) {}
    await _player.dispose();
  }
}
