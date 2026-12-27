import 'package:material_ui/material_ui.dart';

import '../models/report.dart';
import '../services/backend.dart';
import '../state/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';
import '../widgets/score.dart';
import 'corrected_cv_screen.dart';
import 'payment_screen.dart';
import 'tools_screens.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.reportId});
  final String reportId;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  Stream<CvReport?>? _report;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= AppScope.of(context).backend.report(widget.reportId);
  }

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _delete() async {
    final backend = AppScope.of(context).backend;
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this report?'),
        content: const Text(
          'The CV and results are removed, including a corrected CV you paid for.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await backend.deleteReport(widget.reportId);
      navigator.pop();
    } on BackendException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<CvReport?>(
    stream: _report,
    builder: (context, snapshot) {
      final report = snapshot.data;
      if (report == null) {
        return GlowScaffold(
          appBar: AppBar(),
          body: Center(
            child: snapshot.hasError
                ? const Text('Could not load this report.')
                : const CircularProgressIndicator(),
          ),
        );
      }
      return DefaultTabController(
        length: 3,
        child: GlowScaffold(
          appBar: AppBar(
            title: Text(report.jobTitle),
            actions: [
              IconButton(
                tooltip: 'Delete report',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Score'),
                Tab(text: 'Errors'),
                Tab(text: 'Skills'),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              _scoreTab(report),
              _errorsTab(report),
              _skillsTab(report),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: () => _open(
                  report.paid
                      ? CorrectedCvScreen(reportId: report.id)
                      : PaymentScreen(
                          reportId: report.id,
                          preview: report.preview,
                        ),
                ),
                icon: Icon(report.paid ? Icons.description : Icons.lock),
                label: Text(
                  report.paid ? 'View corrected CV' : 'Unlock corrected CV',
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _scoreTab(CvReport r) {
    const labels = {
      'grammar': 'Grammar and spelling',
      'formatting': 'Formatting',
      'skills': 'Skills for this job',
      'content': 'Descriptions',
      'ats': 'Screening software (ATS)',
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        HeroPanel(
          child: Column(
            children: [
              ScoreRing(r.overall, size: 150),
              const SizedBox(height: 16),
              Text(r.summary, textAlign: TextAlign.center),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final label in labels.entries) ...[
          Text('${label.value}: ${r.scores[label.key] ?? 0}'),
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: LinearProgressIndicator(
              value: (r.scores[label.key] ?? 0) / 100,
              color: scoreColor(r.scores[label.key] ?? 0),
              minHeight: 8,
            ),
          ),
        ],
        const Text('Scores are AI estimates, not an employer\'s decision.'),
        const SectionTitle('Career tools'),
        for (final tool in [
          (
            Icons.compare_arrows,
            'Match a job advertisement',
            JobMatchScreen(reportId: r.id),
          ),
          (
            Icons.mail_outline,
            'Cover letter',
            CoverLetterScreen(reportId: r.id),
          ),
          (
            Icons.record_voice_over,
            'Interview practice',
            InterviewScreen(reportId: r.id),
          ),
        ])
          Card(
            child: ListTile(
              leading: Icon(tool.$1),
              title: Text(tool.$2),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(tool.$3),
            ),
          ),
      ],
    );
  }

  Widget _errorsTab(CvReport r) {
    if (r.issues.isEmpty) return const Center(child: Text('No errors found.'));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final i in r.issues)
          Card(
            child: ExpansionTile(
              leading: Icon(
                Icons.error_outline,
                color: i.severity == 'high'
                    ? Colors.red
                    : i.severity == 'medium'
                    ? Colors.orange
                    : Colors.blueGrey,
              ),
              title: Text(i.problem),
              subtitle: Text('${i.category} - ${i.severity}'),
              childrenPadding: const EdgeInsets.all(16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (i.excerpt.isNotEmpty) Text('In your CV: "${i.excerpt}"'),
                const SizedBox(height: 8),
                Text('Try: ${i.suggestion}'),
              ],
            ),
          ),
      ],
    );
  }

  Widget _skillsTab(CvReport r) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const SectionTitle('Strengths'),
      BulletList(r.strengths, icon: Icons.check_circle_outline),
      const SectionTitle('Missing skills'),
      BulletList(r.missingSkills, icon: Icons.add_circle_outline),
      const SectionTitle('Missing qualifications'),
      BulletList(r.missingQualifications, icon: Icons.school_outlined),
      const SectionTitle('Suggestions'),
      BulletList(r.suggestions, icon: Icons.lightbulb_outline),
    ],
  );
}
