import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'report_view.dart';
import 'pdf_report.dart';
import 'csv_report.dart';

enum Format { csv, pdf }

typedef ShareFile = Future<void> Function(File file, String mime);
typedef Render = Future<Uint8List> Function(
    ReportView report, bool Function() valid);

class ReportExport {
  final Future<Directory> Function() directory;
  final ShareFile share;
  final Render pdf;
  const ReportExport(
      {this.directory = getTemporaryDirectory,
      this.share = _share,
      this.pdf = _pdf});
  static Future<Uint8List> _pdf(ReportView view, bool Function() valid) =>
      PdfReport.generate(view, valid: valid);
  static Future<void> _share(File file, String mime) async {
    final result = await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: mime)], subject: 'NogorSheba'));
    if (result.status == ShareResultStatus.unavailable) {
      throw StateError('Share unavailable');
    }
  }

  Future<void> send(
      ReportView view, Format format, bool Function() valid) async {
    void check() {
      if (!valid()) throw StateError('Session or selection changed');
    }

    check();
    final bytes =
        format == Format.csv ? csvReport(view) : await pdf(view, valid);
    check();
    final root = await directory();
    check();
    final folder = await root.createTemp('ns-analytics-');
    try {
      check();
      final file = File(
          '${folder.path}/NogorSheba_${view.data.now.toUtc().microsecondsSinceEpoch}.${format.name}');
      await file.writeAsBytes(bytes, flush: true);
      check();
      await share(file, format == Format.csv ? 'text/csv' : 'application/pdf');
    } finally {
      if (await folder.exists()) await folder.delete(recursive: true);
    }
  }
}
