import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../l10n/l10n.dart';
import '../state/app_settings.dart';

/// "বাং | EN" — এক ট্যাপে ভাষা বদল (লগইন, পরিচিতি ও হোমের app bar-এ)।
/// বর্তমান ভাষাটি হাইলাইট করা; সেটিংসে "ফোনের ভাষা"-ও বাছা যায়।
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final bn = appSettings.isBangla;
    Widget side(String text, bool active) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? pal.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(text,
              style: TextStyle(
                  color: active ? pal.onPrimary : pal.text,
                  fontSize: 14,
                  fontWeight: active ? FontWeight.bold : FontWeight.normal)),
        );
    return Semantics(
      button: true,
      label: '${context.l10n.switchLanguage}: ${bn ? 'বাংলা' : 'English'}',
      excludeSemantics: true,
      child: Tooltip(
        message: context.l10n.switchLanguage,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => appSettings
              .setLanguage(bn ? LanguageMode.english : LanguageMode.bangla),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  border: Border.all(color: pal.primary),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  side('বাং', bn),
                  side('EN', !bn),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
