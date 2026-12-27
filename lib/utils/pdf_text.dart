/// The built-in PDF fonts only cover Latin-1, so map common typography first.
String pdfSafe(String input) {
  const replacements = {
    '\u2018': "'",
    '\u2019': "'",
    '\u201C': '"',
    '\u201D': '"',
    '\u2013': '-',
    '\u2014': '-',
    '\u2026': '...',
    '\u2022': '-',
    '\u00A0': ' ',
    '\u2192': '->',
    '\t': ' ',
  };
  final out = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final mapped = replacements[char];
    if (mapped != null) {
      out.write(mapped);
    } else if (rune == 10 ||
        (rune >= 32 && rune < 127) ||
        (rune >= 161 && rune <= 255)) {
      out.write(char);
    } else {
      out.write('?');
    }
  }
  return out.toString();
}
