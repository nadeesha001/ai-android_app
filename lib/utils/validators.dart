const maxPdfBytes = 3 * 1024 * 1024;

String? validateName(String? v) =>
    (v == null || v.trim().length < 2) ? 'Enter your name' : null;

String? validateEmail(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '')
    ? null
    : 'Enter a valid email address';

String? validatePassword(String? v) =>
    (v == null || v.length < 8) ? 'Use at least 8 characters' : null;

/// Returns a message for an unusable file, or null if it can be uploaded.
String? validatePdf(List<int> bytes) {
  if (bytes.length > maxPdfBytes) return 'The PDF must be 3 MB or smaller.';
  if (bytes.length < 5 || String.fromCharCodes(bytes.take(5)) != '%PDF-') {
    return 'That file is not a valid PDF.';
  }
  return null;
}
