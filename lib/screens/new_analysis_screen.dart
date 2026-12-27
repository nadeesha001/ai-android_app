import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/jobs.dart';
import '../state/app_scope.dart';
import '../utils/validators.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';
import 'report_screen.dart';

class NewAnalysisScreen extends StatefulWidget {
  const NewAnalysisScreen({super.key});

  @override
  State<NewAnalysisScreen> createState() => _NewAnalysisScreenState();
}

class _NewAnalysisScreenState extends State<NewAnalysisScreen> {
  Uint8List? _bytes;
  String _fileName = '';
  String? _jobId;
  bool _consent = false;

  Future<void> _pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final problem = validatePdf(bytes);
    if (problem != null) return showMessage(context, problem);
    setState(() {
      _bytes = bytes;
      _fileName = file.name;
    });
  }

  Future<void> _analyse() async {
    final id = await AppScope.of(
      context,
    ).backend.analyze(_bytes!, _fileName, _jobId!);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ReportScreen(reportId: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final demo = AppScope.of(context).backend.isDemo;
    final ready = _bytes != null && _jobId != null && _consent;
    return GlowScaffold(
      appBar: AppBar(title: const Text('Analyse CV')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (demo)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Demo mode: your file is not read. The result is made-up sample data.',
                ),
              ),
            ),
          const SectionTitle('1. Choose your CV (PDF, English, up to 3 MB)'),
          OutlinedButton.icon(
            onPressed: _pick,
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(_bytes == null ? 'Choose PDF' : _fileName),
          ),
          const SectionTitle('2. Choose the job you want'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final job in jobRoles.entries)
                ChoiceChip(
                  label: Text(job.value),
                  selected: _jobId == job.key,
                  onSelected: (_) => setState(() => _jobId = job.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          CheckboxListTile(
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'I agree to my CV being uploaded and processed by Google Gemini.',
            ),
          ),
          const SizedBox(height: 16),
          BusyButton(
            label: 'Analyse (may take a minute)',
            icon: Icons.auto_awesome,
            onPressed: ready ? _analyse : null,
          ),
        ],
      ),
    );
  }
}
