import 'dart:typed_data';

import 'package:careerpilot_ai/models/cv_document.dart';
import 'package:careerpilot_ai/services/backend.dart';
import 'package:careerpilot_ai/services/demo_backend.dart';
import 'package:careerpilot_ai/services/demo_data.dart';
import 'package:careerpilot_ai/utils/pdf_text.dart';
import 'package:careerpilot_ai/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('input validation', () {
    expect(validateEmail('a@b.lk'), isNull);
    expect(validateEmail('a@b'), isNotNull);
    expect(validatePassword('short'), isNotNull);
    expect(validatePdf('%PDF-1.7'.codeUnits), isNull);
    expect(
      validatePdf([
        ...'%PDF-'.codeUnits,
        ...List<int>.filled(maxPdfBytes - 5, 0),
      ]),
      isNull,
    );
    expect(validatePdf('hello world'.codeUnits), isNotNull);
    expect(validatePdf(List.filled(maxPdfBytes + 1, 0)), isNotNull);
  });

  test('PDF text is reduced to supported characters', () {
    expect(pdfSafe('\u201Chi\u201D \u2013 ok'), '"hi" - ok');
    expect(pdfSafe('\u0D85'), '?');
  });

  test('corrected CV flags unfilled placeholders', () {
    expect(CvDocument.fromMap(demoCorrected).hasPlaceholders, isTrue);
  });

  test('corrected CV stays locked until payment', () async {
    final backend = DemoBackend(delay: Duration.zero);
    final id = await backend.analyze(
      // The demo never reads the file.
      Uint8List(0),
      'cv.pdf',
      'accountant',
    );
    expect((await backend.report(id).first)!.jobTitle, 'Accountant');
    await expectLater(
      backend.correctedCv(id),
      throwsA(isA<BackendException>()),
    );
    await backend.confirmPayment(id);
    expect((await backend.correctedCv(id)).corrected.fullName, isNotEmpty);
  });
}
