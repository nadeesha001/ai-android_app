import 'package:material_ui/material_ui.dart';

import '../models/cv_document.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';

/// Edits the document in place.
class EditCvScreen extends StatelessWidget {
  const EditCvScreen({super.key, required this.cv});
  final CvDocument cv;

  Widget _field(String label, String value, ValueChanged<String> onChanged) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: value,
          maxLines: null,
          decoration: InputDecoration(labelText: label),
          onChanged: onChanged,
        ),
      );

  List<String> _lines(String value) => value
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) => GlowScaffold(
    appBar: AppBar(title: const Text('Edit CV')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field('Full name', cv.fullName, (v) => cv.fullName = v),
          _field('Headline', cv.headline, (v) => cv.headline = v),
          _field(
            'Contact (one per line)',
            cv.contact.join('\n'),
            (v) => cv.contact = _lines(v),
          ),
          _field('Summary', cv.summary, (v) => cv.summary = v),
          for (final section in cv.sections) ...[
            SectionTitle(section.title),
            for (final item in section.items) ...[
              _field('Heading', item.heading, (v) => item.heading = v),
              _field('Subheading', item.subheading, (v) => item.subheading = v),
              _field(
                'Points (one per line)',
                item.bullets.join('\n'),
                (v) => item.bullets = _lines(v),
              ),
              const Divider(),
            ],
          ],
        ],
      ),
    ),
  );
}
