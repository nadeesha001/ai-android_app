import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../models/cv_document.dart';
import '../services/backend.dart';
import '../state/app_scope.dart';
import '../utils/cv_pdf.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';
import 'edit_cv_screen.dart';

class CorrectedCvScreen extends StatefulWidget {
  const CorrectedCvScreen({super.key, required this.reportId});
  final String reportId;

  @override
  State<CorrectedCvScreen> createState() => _CorrectedCvScreenState();
}

class _CorrectedCvScreenState extends State<CorrectedCvScreen> {
  Future<UnlockedCv>? _cv;
  CvTemplate _template = CvTemplate.classic;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _cv ??= AppScope.of(context).backend.correctedCv(widget.reportId);
  }

  Future<void> _share(CvDocument cv) async {
    final name = cv.fullName.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
    await Printing.sharePdf(
      bytes: await buildCvPdf(cv, _template),
      filename: '${name}_CV.pdf',
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<UnlockedCv>(
    future: _cv,
    builder: (context, snapshot) {
      final data = snapshot.data;
      if (data == null) {
        return GlowScaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? Text('${snapshot.error}')
                : const CircularProgressIndicator(),
          ),
        );
      }
      final cv = data.corrected;
      return DefaultTabController(
        length: 2,
        child: GlowScaffold(
          appBar: AppBar(
            title: const Text('Corrected CV'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => EditCvScreen(cv: cv),
                    ),
                  );
                  if (mounted) setState(() {});
                },
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Corrected'),
                Tab(text: 'Original text'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (cv.hasPlaceholders)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'Replace the [bracketed] placeholders with your real details '
                          'before downloading. Tap the pencil to edit.',
                        ),
                      ),
                    ),
                  SelectableText(cv.toPlainText()),
                  const SectionTitle('Design'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in CvTemplate.values)
                        ChoiceChip(
                          label: Text(
                            t == CvTemplate.classic ? 'Classic' : 'Modern',
                          ),
                          selected: _template == t,
                          onSelected: (_) => setState(() => _template = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  BusyButton(
                    label: 'Download or share PDF',
                    icon: Icons.download,
                    onPressed: () => _share(cv),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Check every line before you send it. AI can make mistakes. '
                    'Edits are kept only until you close this screen.',
                  ),
                ],
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SelectableText(data.originalText),
              ),
            ],
          ),
        ),
      );
    },
  );
}
