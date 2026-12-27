class CvItem {
  CvItem({this.heading = '', this.subheading = '', List<String>? bullets})
    : bullets = bullets ?? [];

  String heading, subheading;
  List<String> bullets;
}

class CvSection {
  CvSection({required this.title, required this.items});

  String title;
  List<CvItem> items;
}

/// The AI-corrected CV. Fields are mutable so the user can edit before export.
class CvDocument {
  CvDocument({
    required this.fullName,
    required this.headline,
    required this.contact,
    required this.summary,
    required this.sections,
  });

  factory CvDocument.fromMap(Map<dynamic, dynamic> m) {
    List<String> strings(Object? v) =>
        v is List ? v.map((e) => '$e').toList() : <String>[];
    List<Map<dynamic, dynamic>> maps(Object? v) =>
        v is List ? v.whereType<Map<dynamic, dynamic>>().toList() : [];
    return CvDocument(
      fullName: '${m['fullName'] ?? ''}',
      headline: '${m['headline'] ?? ''}',
      contact: strings(m['contact']),
      summary: '${m['summary'] ?? ''}',
      sections: [
        for (final s in maps(m['sections']))
          CvSection(
            title: '${s['title'] ?? ''}',
            items: [
              for (final i in maps(s['items']))
                CvItem(
                  heading: '${i['heading'] ?? ''}',
                  subheading: '${i['subheading'] ?? ''}',
                  bullets: strings(i['bullets']),
                ),
            ],
          ),
      ],
    );
  }

  String fullName, headline, summary;
  List<String> contact;
  List<CvSection> sections;

  /// True while the AI's [placeholders] still need the user's real figures.
  bool get hasPlaceholders => RegExp(r'\[[^\]]+\]').hasMatch(toPlainText());

  String toPlainText() => [
    fullName,
    headline,
    contact.join(' | '),
    summary,
    for (final s in sections) ...[
      s.title.toUpperCase(),
      for (final i in s.items) ...[
        i.heading,
        i.subheading,
        ...i.bullets.map((b) => '- $b'),
      ],
    ],
  ].where((line) => line.isNotEmpty).join('\n');
}
