import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:flutter_application_1/config/app_theme.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/state/app_settings.dart';

/// একটি স্ক্রিন অ্যাপের মতো localization ও থিমসহ (ডিফল্ট ইংরেজি, গাঢ়)।
Widget testApp(Widget home,
    {Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.dark}) {
  pal = themeMode == ThemeMode.light ? AppPalette.light : AppPalette.dark;
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: [
      AppL10nDelegate(appSettings.banglaDigits),
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    theme: lightTheme,
    darkTheme: darkTheme,
    themeMode: themeMode,
    home: home,
  );
}
