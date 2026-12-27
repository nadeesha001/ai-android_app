import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/report.dart';
import '../state/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';
import '../widgets/score.dart';

/// Shared frame: keeps one live subscription to the report.
class _ReportTool extends StatefulWidget {
  const _ReportTool({
    required this.reportId,
    required this.title,
    required this.builder,
  });

  final String reportId, title;
  final List<Widget> Function(BuildContext, CvReport) builder;

  @override
  State<_ReportTool> createState() => _ReportToolState();
}

class _ReportToolState extends State<_ReportTool> {
  Stream<CvReport?>? _report;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= AppScope.of(context).backend.report(widget.reportId);
  }

  @override
  Widget build(BuildContext context) => GlowScaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: StreamBuilder<CvReport?>(
      stream: _report,
      builder: (context, snapshot) {
        final report = snapshot.data;
        if (report == null) {
          return const Center(child: CircularProgressIndicator());
        }
        // Not a lazy list, so typed text survives scrolling.
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.builder(context, report),
          ),
        );
      },
    ),
  );
}

class JobMatchScreen extends StatefulWidget {
  const JobMatchScreen({super.key, required this.reportId});
  final String reportId;

  @override
  State<JobMatchScreen> createState() => _JobMatchScreenState();
}

class _JobMatchScreenState extends State<JobMatchScreen> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ReportTool(
    reportId: widget.reportId,
    title: 'Job advertisement match',
    builder: (context, report) => [
      TextField(
        controller: _text,
        minLines: 5,
        maxLines: 10,
        maxLength: 6000,
        decoration: const InputDecoration(
          labelText: 'Paste the job advertisement',
        ),
      ),
      BusyButton(
        label: 'Check match',
        icon: Icons.compare_arrows,
        onPressed: () async {
          final backend = AppScope.of(context).backend;
          if (_text.text.trim().length < 50) {
            return showMessage(context, 'Paste at least 50 characters.');
          }
          await backend.matchJob(widget.reportId, _text.text.trim());
        },
      ),
      if (report.match case final match?) ...[
        const SizedBox(height: 16),
        Center(child: ScoreRing(match.score)),
        const SectionTitle('You meet'),
        BulletList(match.matched, icon: Icons.check_circle_outline),
        const SectionTitle('Not shown in your CV'),
        BulletList(match.missing, icon: Icons.remove_circle_outline),
        const SectionTitle('Advice'),
        BulletList(match.advice, icon: Icons.lightbulb_outline),
      ],
    ],
  );
}

class CoverLetterScreen extends StatefulWidget {
  const CoverLetterScreen({super.key, required this.reportId});
  final String reportId;

  @override
  State<CoverLetterScreen> createState() => _CoverLetterScreenState();
}

class _CoverLetterScreenState extends State<CoverLetterScreen> {
  final _company = TextEditingController();

  @override
  void dispose() {
    _company.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ReportTool(
    reportId: widget.reportId,
    title: 'Cover letter',
    builder: (context, report) => [
      TextField(
        controller: _company,
        maxLength: 100,
        decoration: const InputDecoration(labelText: 'Company (optional)'),
      ),
      BusyButton(
        label: report.coverLetter == null ? 'Write letter' : 'Write again',
        icon: Icons.auto_awesome,
        onPressed: () =>
            AppScope.of(context).backend
                .coverLetter(widget.reportId, _company.text.trim()),
      ),
      if (report.coverLetter case final letter?) ...[
        const SizedBox(height: 16),
        SelectableText(letter),
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: letter));
            if (context.mounted) showMessage(context, 'Copied.');
          },
          icon: const Icon(Icons.copy),
          label: const Text('Copy'),
        ),
      ],
    ],
  );
}

class InterviewScreen extends StatelessWidget {
  const InterviewScreen({super.key, required this.reportId});
  final String reportId;

  @override
  Widget build(BuildContext context) => _ReportTool(
    reportId: reportId,
    title: 'Interview practice',
    builder: (context, report) => [
      BusyButton(
        label: report.interview.isEmpty ? 'Get questions' : 'New questions',
        icon: Icons.auto_awesome,
        onPressed: () => AppScope.of(context).backend.interviewPrep(reportId),
      ),
      const SizedBox(height: 16),
      for (final (index, q) in report.interview.indexed)
        Card(
          child: ExpansionTile(
            title: Text('${index + 1}. ${q.question}'),
            childrenPadding: const EdgeInsets.all(16),
            children: [Text(q.tip)],
          ),
        ),
    ],
  );
}
