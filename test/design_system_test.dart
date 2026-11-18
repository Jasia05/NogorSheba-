import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:flutter_application_1/config/app_theme.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/screens/design_system_screen.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/widgets/ui/ui.dart';

import 'test_app.dart';
import 'theme_language_test.dart' show contrast;

/// আসল ফন্ট (Hind Siliguri + Material আইকন) — শুধু এই ফাইলের golden ছবির জন্য।
Future<void> loadAppFonts() async {
  final hind = FontLoader(kFontFamily);
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    hind.addFont(rootBundle.load('assets/fonts/HindSiliguri-$w.ttf'));
  }
  await hind.load();
  await (FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
      .load();
}

Widget _wrap(Widget child,
        {String lang = 'en', ThemeMode mode = ThemeMode.dark}) =>
    testApp(Scaffold(body: Center(child: child)),
        locale: Locale(lang), themeMode: mode);

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadAppFonts();
  });
  setUp(() => appSettings
    ..language = LanguageMode.english
    ..banglaDigits = true);
  tearDown(() {
    appSettings.language = LanguageMode.system;
    pal = AppPalette.dark;
  });

  group('tokens', () {
    for (final p in [AppPalette.light, AppPalette.dark]) {
      final mode = p.isDark ? 'dark' : 'light';
      test('$mode: every status colour is readable on page, card and chip', () {
        pal = p;
        for (final tone in StatusTone.values) {
          for (final bg in [p.bg, p.surface]) {
            expect(contrast(tone.color, bg), greaterThanOrEqualTo(4.5),
                reason: '$mode ${tone.name} on $bg');
          }
          final chip =
              Color.alphaBlend(tone.color.withValues(alpha: 0.15), p.surface);
          expect(contrast(tone.color, chip), greaterThanOrEqualTo(4.5),
              reason: '$mode ${tone.name} chip');
          expect(contrast(Colors.white, tone.strong), greaterThanOrEqualTo(4.5),
              reason: '${tone.name} strong');
        }
        // পাঁচটি অবস্থা পাঁচটি আলাদা রঙ
        expect({for (final t in StatusTone.values) t.color}.length, 5);
      });

      test('$mode: type scale — body text ≥ 16, Bangla font, ≥ 48dp buttons',
          () {
        final theme = p.isDark ? darkTheme : lightTheme;
        final t = theme.textTheme;
        for (final s in [t.bodyLarge, t.bodyMedium, t.bodySmall]) {
          expect(s!.fontSize, greaterThanOrEqualTo(16));
          expect(s.fontFamily, kFontFamily);
        }
        expect(theme.textTheme.labelSmall!.fontSize, greaterThanOrEqualTo(14));
        for (final style in [
          theme.filledButtonTheme.style,
          theme.outlinedButtonTheme.style,
          theme.textButtonTheme.style,
        ]) {
          expect(style!.minimumSize!.resolve({})!.height,
              greaterThanOrEqualTo(Sizes.minTap));
        }
      });
    }

    test('statuses use the semantic colours', () {
      pal = AppPalette.light;
      expect(ComplaintStatus.pending.color, pal.pending);
      expect(ComplaintStatus.inProgress.color, pal.inProgress);
      expect(ComplaintStatus.repaired.color, pal.resolved);
      expect(severityColor(5), pal.urgent);
    });

    test('font is bundled with its licence', () {
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        expect(File('assets/fonts/HindSiliguri-$w.ttf').lengthSync(),
            greaterThan(100000));
      }
      expect(File('assets/fonts/OFL.txt').readAsStringSync(),
          contains('SIL Open Font License'));
    });

    test('every icon-only button has a text label (tooltip)', () {
      final offenders = <String>[];
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final src = f.readAsStringSync();
        for (final m in RegExp(r'\bIconButton(\.(?:filled|filledTonal|outlined))?\(').allMatches(src)) {
          // মিলানো বন্ধনী পর্যন্ত এই বোতামের আর্গুমেন্ট
          var depth = 0, i = m.end - 1;
          for (; i < src.length; i++) {
            if (src[i] == '(') depth++;
            if (src[i] == ')' && --depth == 0) break;
          }
          final args = src.substring(m.end, i);
          if (!args.contains('tooltip:')) {
            final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
            offenders.add('${f.path}:$line');
          }
        }
      }
      expect(offenders, isEmpty);
    });
  });

  group('components', () {
    testWidgets('severity badge: words + number, both languages',
        (tester) async {
      await tester.pumpWidget(_wrap(const SeverityBadge(severity: 4)));
      expect(find.text('High · 4/5'), findsOneWidget);
      expect(
          find.bySemanticsLabel('Severity: High, 4 out of 5'), findsOneWidget);

      appSettings.language = LanguageMode.bangla;
      await tester
          .pumpWidget(_wrap(const SeverityBadge(severity: 4), lang: 'bn'));
      expect(find.text('বেশি · ৪/৫'), findsOneWidget);

      await tester
          .pumpWidget(_wrap(const SeverityBadge(severity: 0), lang: 'bn'));
      expect(find.text('রেটিং নেই'), findsOneWidget);
    });

    testWidgets('status chip: icon + text, read as "Status: …"',
        (tester) async {
      await tester.pumpWidget(_wrap(
          StatusChip(status: ComplaintStatus.inProgress, citizenView: true)));
      expect(find.text('Repair In Progress'), findsOneWidget);
      expect(find.byIcon(Icons.engineering_rounded), findsOneWidget);
      expect(
          find.bySemanticsLabel('Status: Repair In Progress'), findsOneWidget);
    });

    testWidgets('buttons: ≥ 48dp, large 56dp, loading cannot be tapped',
        (tester) async {
      var taps = 0;
      await tester
          .pumpWidget(_wrap(Column(mainAxisSize: MainAxisSize.min, children: [
        AppButton.primary(label: 'A', onPressed: () => taps++),
        AppButton.secondary(label: 'B', onPressed: () => taps++),
        AppButton.primary(label: 'C', large: true, onPressed: () => taps++),
        AppButton.primary(label: 'D', loading: true, onPressed: () => taps++),
      ])));
      expect(tester.getSize(find.byType(FilledButton).first).height,
          greaterThanOrEqualTo(48));
      expect(tester.getSize(find.byType(OutlinedButton)).height,
          greaterThanOrEqualTo(48));
      expect(tester.getSize(find.byType(FilledButton).at(1)).height,
          greaterThanOrEqualTo(56));
      await tester.tap(find.text('D'));
      await tester.tap(find.text('A'));
      expect(taps, 1);
    });

    testWidgets('error state: plain message + retry; empty state action',
        (tester) async {
      var retried = 0, acted = 0;
      await tester.pumpWidget(_wrap(SingleChildScrollView(
        child: Column(children: [
          ErrorState(message: tr.errorBodyNetwork, onRetry: () => retried++),
          EmptyState(
              icon: Icons.inbox_rounded,
              title: tr.emptyComplaintsTitle,
              actionLabel: tr.navReport,
              onAction: () => acted++),
        ]),
      )));
      expect(find.text('Something went wrong'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.tap(find.text('Report'));
      expect([retried, acted], [1, 1]);
    });

    testWidgets('timeline: each step is read with its state', (tester) async {
      await tester.pumpWidget(_wrap(const StepTimeline(steps: [
        TimelineStep(title: 'Reported', subtitle: '3 Nov'),
        TimelineStep(title: 'Accepted', state: TimelineStepState.current),
        TimelineStep(title: 'Resolved', state: TimelineStepState.upcoming),
      ])));
      expect(find.bySemanticsLabel('Reported, Done, 3 Nov'), findsOneWidget);
      expect(find.bySemanticsLabel('Accepted, Current step'), findsOneWidget);
      expect(find.bySemanticsLabel('Resolved, Not yet'), findsOneWidget);
    });
  });

  group('gallery: both themes × both languages', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final lang in ['en', 'bn']) {
        final name = '${mode.name}_$lang';
        testWidgets(name, (tester) async {
          appSettings.language =
              lang == 'bn' ? LanguageMode.bangla : LanguageMode.english;
          tester.view
            ..physicalSize = const Size(412 * 2, 3000 * 2)
            ..devicePixelRatio = 2;
          tester.platformDispatcher.accessibilityFeaturesTestValue =
              const FakeAccessibilityFeatures(disableAnimations: true);
          addTearDown(() {
            tester.view.reset();
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
          });
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(testApp(const DesignSystemScreen(),
              locale: Locale(lang), themeMode: mode));
          await tester.pump();

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await expectLater(find.byType(DesignSystemScreen),
              matchesGoldenFile('goldens/design_system_$name.png'));
          handle.dispose();
        });
      }
    }
  });
}
