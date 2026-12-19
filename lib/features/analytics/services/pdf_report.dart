import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'report_view.dart';

/// Flutter's text engine shapes Bangla before embedding pages. This produces
/// portable visual reports. The CSV remains the machine-readable alternative.
class PdfReport {
  static const _family = 'AnalyticsHind';
  static Future<void>? _fonts;
  static Future<void> _load() async {
    final loader = FontLoader(_family);
    for (final weight in ['Regular', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/HindSiliguri-$weight.ttf'));
    }
    await loader.load();
  }

  static Future<Uint8List> generate(ReportView view,
      {required bool Function() valid}) async {
    try {
      await (_fonts ??= _load());
    } catch (_) {
      _fonts = null;
      rethrow;
    }
    final doc = pw.Document(
        title: 'NogorSheba · ${view.l.anTitle}', author: 'NogorSheba');
    int page = 0;
    void check() {
      if (!valid()) throw StateError('Stale export');
    }

    check();
    var sheet = _Sheet(view, ++page);
    Future<void> finish() async {
      check();
      final png = await sheet.png();
      check();
      final image = pw.MemoryImage(png);
      doc.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(image,
              width: PdfPageFormat.a4.width,
              height: PdfPageFormat.a4.height,
              fit: pw.BoxFit.fill)));
    }

    for (final section in view.summary) {
      check();
      if (sheet.y > 670) {
        await finish();
        sheet = _Sheet(view, ++page);
      }
      sheet.heading(section.heading);
      for (final line in section.lines) {
        if (!sheet.row(line)) {
          await finish();
          sheet = _Sheet(view, ++page)..heading(section.heading);
          if (!sheet.row(line)) throw StateError('Row exceeds page');
        }
      }
      sheet.y += 10;
    }
    await finish();
    return doc.save();
  }
}

class _Sheet {
  final _recorder = ui.PictureRecorder();
  late final ui.Canvas c = ui.Canvas(_recorder);
  double y = 100;
  final ReportView view;
  static const ink = Color(0xff11354a),
      teal = Color(0xff00665f),
      mist = Color(0xffe5f5f2),
      white = Color(0xffffffff);
  _Sheet(this.view, int page) {
    c.scale(2);
    fill(0, 0, 600, 849, white);
    fill(0, 0, 600, 76, ink);
    fill(0, 76, 600, 4, teal);
    text('NogorSheba', 32, 15, 21, white);
    text(view.l.anTitle, 32, 43, 13, white);
    text(view.stamp(view.data.now), 340, 28, 12, white);
    fill(32, 794, 536, 1, mist);
    text('NogorSheba   /   ${view.l.anCached}', 32, 806, 11, teal);
    text('# ${view.number(page)}', 517, 805, 12, ink);
  }
  void fill(double x, double t, double w, double h, Color color) =>
      c.drawRect(Rect.fromLTWH(x, t, w, h), Paint()..color = color);
  TextPainter painter(
          String s, double size, Color color, bool bold, double max) =>
      TextPainter(
        text: TextSpan(
            text: s,
            style: TextStyle(
                fontFamily: PdfReport._family,
                fontSize: size,
                color: color,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                height: 1.43)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: max);
  void text(String s, double x, double t, double size, Color color) {
    final p = painter(s, size, color, true, 568 - x);
    p.paint(c, Offset(x, t));
    p.dispose();
  }

  void heading(String s) {
    fill(32, y, 536, 32, mist);
    fill(32, y, 4, 32, teal);
    text(s, 44, y + 5, 14, teal);
    y += 35;
  }

  bool row(Line row) {
    final note = row.value.isEmpty;
    final left = painter(row.label, 12, ink, false, note ? 514 : 250);
    final right = painter(row.value, 12, teal, true, 246);
    try {
      final h = (note ? left.height : math.max(left.height, right.height)) + 13;
      if (y + h > 780) return false;
      left.paint(c, Offset(42, y + 5));
      if (!note) right.paint(c, Offset(310, y + 5));
      if (row.fraction != null) {
        fill(310, y + h - 5, 242, 2, mist);
        fill(310, y + h - 5, 242 * row.fraction!, 2, teal);
      }
      fill(32, y + h - 1, 536, 0.6, mist);
      y += h;
      return true;
    } finally {
      left.dispose();
      right.dispose();
    }
  }

  Future<Uint8List> png() async {
    final picture = _recorder.endRecording();
    try {
      final image = await picture.toImage(1200, 1698);
      try {
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        if (bytes == null) throw StateError('Rendering failed');
        return bytes.buffer
            .asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}
