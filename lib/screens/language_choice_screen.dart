import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../l10n/l10n.dart';
import '../state/app_settings.dart';
import '../state/user_profile.dart';

/// নতুন অ্যাকাউন্টের প্রথম পাতা: "ভাষা বেছে নিন / Choose your language"।
/// দুটি বড় বোতাম, প্রতিটি নিজের ভাষায় লেখা। লগইন স্ক্রিনে টগল করা থাকলে সেটি চিহ্নিত।
class LanguageChoiceScreen extends StatelessWidget {
  const LanguageChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final suggested = profileController.suggestedLanguage;
    Widget choice(LanguageMode mode, String label, String hint) {
      final selected = suggested == mode;
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => profileController.chooseLanguage(mode),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(88),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              backgroundColor: selected ? pal.primary : pal.surface,
              foregroundColor: selected ? pal.onPrimary : pal.text,
              side: BorderSide(color: pal.primary, width: 2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold)),
                    Text(hint, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              if (selected) const Icon(Icons.check_circle_rounded, size: 32),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.translate_rounded, size: 64, color: pal.primary),
                  const SizedBox(height: 16),
                  Text(l.chooseLanguageTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: pal.text,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          height: 1.3)),
                  const SizedBox(height: 28),
                  // প্রতিটি নিজের ভাষায় — বর্তমান ভাষা যা-ই হোক
                  choice(LanguageMode.bangla, 'বাংলা', 'সব লেখা ও ভয়েস বাংলায়'),
                  const SizedBox(height: 16),
                  choice(LanguageMode.english, 'English',
                      'All text and voice in English'),
                  const SizedBox(height: 24),
                  Text(l.chooseLanguageSub,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: pal.textMuted, fontSize: 14)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
