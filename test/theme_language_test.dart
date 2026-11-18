import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/config/app_theme.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/screens/credits_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';

/// WCAG আপেক্ষিক উজ্জ্বলতা ও কনট্রাস্ট (স্বচ্ছ রঙ আগে পটভূমির সাথে মেশানো)।
double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

Color _over(Color fg, Color bg) => Color.from(
    alpha: 1,
    red: fg.r * fg.a + bg.r * (1 - fg.a),
    green: fg.g * fg.a + bg.g * (1 - fg.a),
    blue: fg.b * fg.a + bg.b * (1 - fg.a));

double contrast(Color fg, Color bg) {
  final f = _over(fg, bg);
  final a = _lum(f), b = _lum(bg);
  return (max(a, b) + 0.05) / (min(a, b) + 0.05);
}

void main() {
  setUpAll(initializeDateFormatting);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appSettings
      ..language = LanguageMode.english
      ..themeMode = ThemeMode.dark
      ..banglaDigits = true;
  });
  tearDown(() {
    appSettings
      ..language = LanguageMode.system
      ..themeMode = ThemeMode.system
      ..banglaDigits = true;
    pal = AppPalette.dark;
  });

  group('colour contrast (WCAG AA ≥ 4.5:1)', () {
    for (final p in [AppPalette.light, AppPalette.dark]) {
      final mode = p.isDark ? 'dark' : 'light';
      test('$mode: text and meaning colours on page and cards', () {
        for (final bg in [p.bg, p.surface]) {
          for (final (name, c) in [
            ('text', p.text),
            ('textMuted', p.textMuted),
            ('primary', p.primary),
            ('danger', p.danger),
            ('warning', p.warning),
            ('caution', p.caution),
            ('success', p.success),
            ('info', p.info),
            ('accent', p.accent),
            ('neutral', p.neutral),
          ]) {
            expect(contrast(c, bg), greaterThanOrEqualTo(4.5),
                reason: '$mode $name on $bg');
          }
        }
        expect(contrast(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5));
      });

      test('$mode: status and severity colours, also on their chip tint', () {
        pal = p;
        for (final s in ComplaintStatus.values) {
          final chip = _over(s.color.withValues(alpha: 0.15), p.surface);
          expect(contrast(s.color, chip), greaterThanOrEqualTo(4.5),
              reason: '$mode ${s.name}');
          expect(
              contrast(Colors.white, s.strongColor), greaterThanOrEqualTo(4.5),
              reason: '$mode ${s.name} marker');
        }
        for (var sev = 0; sev <= 5; sev++) {
          expect(contrast(severityColor(sev), p.surface),
              greaterThanOrEqualTo(4.5),
              reason: '$mode severity $sev');
        }
        // pending, accepted/in progress, repaired স্পষ্টভাবে আলাদা
        expect({for (final s in ComplaintStatus.values) s.color}.length, 3);
      });
    }

    test('strong backgrounds keep white text readable in both modes', () {
      for (final c in [
        AppPalette.strongDanger,
        AppPalette.strongWarning,
        AppPalette.strongSuccess,
        AppPalette.strongInfo,
        AppPalette.strongNeutral,
        AppPalette.strongOffline,
      ]) {
        expect(contrast(Colors.white, c), greaterThanOrEqualTo(4.5),
            reason: '$c');
      }
    });
  });

  group('switching theme and language', () {
    Color background(WidgetTester tester) =>
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor ??
        Theme.of(tester.element(find.byType(Scaffold).last))
            .scaffoldBackgroundColor;

    testWidgets('theme changes immediately, keeps the open screen',
        (tester) async {
      await tester.pumpWidget(const RoadHazardApp());
      await tester.pump();
      expect(background(tester), AppPalette.dark.bg);

      // অন্য একটি স্ক্রিন খোলা থাকা অবস্থায় বদল
      Navigator.of(tester.element(find.byType(Scaffold).first))
          .push(MaterialPageRoute(builder: (_) => const CreditsScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(CreditsScreen), findsOneWidget);

      await appSettings.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      expect(find.byType(CreditsScreen), findsOneWidget,
          reason: 'navigation kept');
      expect(background(tester), AppPalette.light.bg);
      expect(pal, AppPalette.light);
      // global token ব্যবহার করা লেখাও নতুন রঙে
      final title =
          tester.widget<Text>(find.text('City corporation boundaries'));
      expect(title.style?.color, AppPalette.light.text);
    });

    testWidgets('language changes immediately, keeps the open screen',
        (tester) async {
      await tester.pumpWidget(const RoadHazardApp());
      await tester.pump();
      Navigator.of(tester.element(find.byType(Scaffold).first))
          .push(MaterialPageRoute(builder: (_) => const CreditsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('City corporation boundaries'), findsOneWidget);

      await appSettings.setLanguage(LanguageMode.bangla);
      await tester.pumpAndSettle();
      expect(find.byType(CreditsScreen), findsOneWidget);
      expect(find.text('সিটি কর্পোরেশনের সীমানা'), findsOneWidget);
    });

    testWidgets('বাং / EN toggle on the login screen', (tester) async {
      await tester.pumpWidget(const RoadHazardApp());
      await tester.pump();
      expect(find.text('Citizen Login'), findsOneWidget);
      await tester.tap(find.text('বাং'));
      await tester.pumpAndSettle();
      expect(find.text('নাগরিক লগইন'), findsOneWidget);
      await tester.tap(find.text('EN'));
      await tester.pumpAndSettle();
      expect(find.text('Citizen Login'), findsOneWidget);
    });

    test('theme, language and digits survive an app restart', () async {
      await appSettings.setThemeMode(ThemeMode.light);
      await appSettings.setLanguage(LanguageMode.bangla);
      await appSettings.setBanglaDigits(false);
      final restarted = AppSettings();
      await restarted.load();
      expect(restarted.themeMode, ThemeMode.light);
      expect(restarted.language, LanguageMode.bangla);
      expect(restarted.banglaDigits, isFalse);
      final fresh = AppSettings();
      SharedPreferences.setMockInitialValues({});
      await fresh.load();
      expect(fresh.themeMode, ThemeMode.system, reason: 'default');
      expect(fresh.banglaDigits, isTrue, reason: 'default');
    });
  });

  group('Bangla digits', () {
    test('on: ১২৩ in numbers, dates and text; off: 0–9', () {
      appSettings.language = LanguageMode.bangla;
      expect(num0(2026), '২০২৬');
      expect(dateFmt('d MMM').format(DateTime(2026, 10, 22)), startsWith('২২'));
      expect(tr.dailyLimit(num0(10)), contains('২৪ ঘণ্টায়'));

      appSettings.banglaDigits = false;
      expect(num0(2026), '2026');
      final date = dateFmt('d MMM').format(DateTime(2026, 10, 22));
      expect(date, startsWith('22'));
      expect(date, isNot(contains(RegExp('[০-৯]'))));
      // লেখার ভেতরের অঙ্কও (generated wrapper)
      expect(tr.dailyLimit(num0(10)), contains('24 ঘণ্টায়'));
      expect(tr.dailyLimit(num0(10)), contains('সর্বোচ্চ 10টি'));
      // ইংরেজিতে সেটিং কিছু বদলায় না
      appSettings.language = LanguageMode.english;
      expect(num0(2026), '2026');
    });

    test('digit wrapper is up to date with the translations', () async {
      final run =
          await Process.run('python3', ['-I', 'tools/gen_latin_digits.py']);
      expect(run.exitCode, 0, reason: '${run.stderr}');
      final keys = RegExp(r'^  "(\w+)":', multiLine: true)
          .allMatches(File('lib/l10n/app_en.arb').readAsStringSync())
          .map((m) => m[1]!)
          .where((k) => !k.startsWith('@'))
          .toSet();
      final wrapped = RegExp(r'^  String (?:get )?(\w+)', multiLine: true)
          .allMatches(File('lib/l10n/latin_digits.dart').readAsStringSync())
          .map((m) => m[1]!)
          .toSet();
      expect(wrapped, keys);
    });
  });

  test('no hardcoded user-visible text left in screens and widgets', () {
    // Text(...), tooltip, label, hint, title, message: আক্ষরিক লেখা (প্লেসহোল্ডার বাদে)
    final pat = RegExp(
        r'''(?:Text\(\s*|tooltip:\s*|hintText:\s*|labelText:\s*|message:\s*)(["'])((?:(?!\1).)*)\1''');
    const allowed = {'mAP50', 'বাংলা', 'EN', 'বাং'};
    final offenders = <String>[];
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.contains('/l10n/'))) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.contains('// debug-only') ||
            (i + 1 < lines.length && lines[i + 1].contains('// debug-only'))) {
          continue;
        }
        for (final m in pat.allMatches(line)) {
          // ${...} ও $var বাদ দিয়ে যা থাকে তাতে শব্দ থাকলে সেটা অনূদিত নয়
          final rest = m[2]!
              .replaceAll(RegExp(r'\$\{[^}]*\}'), '')
              .replaceAll(RegExp(r'\$\w+'), '');
          if (RegExp(r'[A-Za-zঀ-৿]{2,}').hasMatch(rest) &&
              !allowed.contains(m[2])) {
            offenders.add('${f.path}:${i + 1}: ${m[2]}');
          }
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
