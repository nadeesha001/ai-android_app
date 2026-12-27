import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/cv_document.dart';
import 'pdf_text.dart';

enum CvTemplate { classic, modern }

Future<Uint8List> buildCvPdf(CvDocument cv, CvTemplate template) {
  final modern = template == CvTemplate.modern;
  final accent = modern ? PdfColor.fromHex('#1F4E99') : PdfColors.black;
  final doc = pw.Document(title: pdfSafe('${cv.fullName} CV'));

  pw.Widget text(
    String value, {
    double size = 11,
    bool bold = false,
    PdfColor? color,
  }) => pw.Text(
    pdfSafe(value),
    style: pw.TextStyle(
      fontSize: size,
      color: color,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    ),
  );

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(48),
      build: (context) => [
        pw.Align(
          alignment: modern ? pw.Alignment.centerLeft : pw.Alignment.center,
          child: pw.Column(
            crossAxisAlignment: modern
                ? pw.CrossAxisAlignment.start
                : pw.CrossAxisAlignment.center,
            children: [
              text(cv.fullName, size: 22, bold: true, color: accent),
              if (cv.headline.isNotEmpty) text(cv.headline, size: 12),
              if (cv.contact.isNotEmpty)
                text(cv.contact.join('  |  '), size: 10),
            ],
          ),
        ),
        pw.SizedBox(height: 10),
        if (cv.summary.isNotEmpty) pw.Paragraph(text: pdfSafe(cv.summary)),
        for (final section in cv.sections) ...[
          pw.SizedBox(height: 6),
          text(
            section.title.toUpperCase(),
            size: 12,
            bold: true,
            color: accent,
          ),
          pw.Divider(height: 8, color: accent, thickness: modern ? 1.5 : 0.5),
          for (final item in section.items) ...[
            if (item.heading.isNotEmpty) text(item.heading, bold: true),
            if (item.subheading.isNotEmpty)
              text(item.subheading, size: 10, color: PdfColors.grey700),
            for (final bullet in item.bullets) pw.Bullet(text: pdfSafe(bullet)),
            pw.SizedBox(height: 4),
          ],
        ],
      ],
    ),
  );
  return doc.save();
}
