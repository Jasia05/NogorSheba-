import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_application_1/features/analytics/services/pdf_report.dart';
import 'package:flutter_application_1/l10n/l10n.dart';
import 'fixtures.dart';

class Proof extends ReportView {
  Proof(super.data, super.l);
  @override
  List<Section> get summary => [
        const Section('বাংলা ও English', [
          Line('অ আ ই ঈ উ ঊ এ ঐ ও ঔ ক খ গ ঘ ঙ · কা কি কী কু কূ কে কৈ কো কৌ'),
          Line(
              'যুক্তাক্ষর · ক্ষ ত্র জ্ঞ শ্র স্ত্র ন্দ্র · সড়ক রক্ষণাবেক্ষণ · ০১২৩৪৫৬৭৮৯ · DNCC 2026'),
        ]),
        ...super.summary,
        Section(l.anHistory,
            [for (int i = 0; i < 25; i++) Line(l.anMonthNote, l.anDefinition)])
      ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);
  for (final lang in ['en', 'bn', 'probe']) {
    test('offline $lang PDF renders, paginates and contains permitted sections',
        () async {
      final l = localizationsFor(Locale(lang == 'en' ? 'en' : 'bn'));
      final data = analyze(sample());
      final view = lang == 'probe' ? Proof(data, l) : ReportView(data, l);
      final summary = view.summary
          .expand((s) => [
                s.heading,
                ...s.lines.map((line) => '${line.label} ${line.value}')
              ])
          .join('\n');
      for (final title in [
        l.anTitle,
        l.anScope,
        l.anPeriod,
        l.anFilters,
        l.anPerf,
        l.anCompare,
        l.anType,
        l.anCoverage,
        l.anUnknown,
        'RHD'
      ]) {
        expect(summary, contains(title));
      }
      expect(summary, isNot(contains('CCC')));
      expect(summary, isNot(contains('private-person')));
      final bytes = await PdfReport.generate(view, valid: () => true);
      final raw = latin1.decode(bytes);
      expect(raw, startsWith('%PDF-'));
      expect(raw.trim(), endsWith('%%EOF'));
      expect(RegExp(r'/Type\s*/Page\b').allMatches(raw).length, greaterThan(1));
      const out = String.fromEnvironment('ANALYTICS_PROOF');
      if (out.isNotEmpty) await File('$out/$lang.pdf').writeAsBytes(bytes);
    });
  }
  test('empty summary reports missing observations without fake totals',
      () async {
    final l = localizationsFor(const Locale('en'));
    final view = ReportView(analyze([]), l);
    expect(view.performance.lines.single.label, l.anNoOfficial);
    expect(await PdfReport.generate(view, valid: () => true), isNotEmpty);
  });
  test('session invalidation aborts page generation', () async {
    final v =
        ReportView(analyze(sample()), localizationsFor(const Locale('en')));
    await expectLater(
        PdfReport.generate(v, valid: () => false), throwsStateError);
  });
}
