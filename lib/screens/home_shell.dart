import 'package:material_ui/material_ui.dart';

import '../data/tips.dart';
import '../models/report.dart';
import '../services/backend.dart';
import '../state/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';
import '../widgets/score.dart';
import 'new_analysis_screen.dart';
import 'profile_tab.dart';
import 'report_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user});
  final AppUser user;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  Stream<List<CvReport>>? _reports;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reports ??= AppScope.of(context).backend.reports();
  }

  void _analyse() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const NewAnalysisScreen()));

  @override
  Widget build(BuildContext context) {
    const titles = ['CareerPilot AI', 'History', 'CV tips', 'Profile'];
    return GlowScaffold(
      appBar: AppBar(title: Text(titles[_tab])),
      body: switch (_tab) {
        2 => const _TipsTab(),
        3 => ProfileTab(user: widget.user),
        _ => StreamBuilder<List<CvReport>>(
          stream: _reports,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(child: Text('Could not load your reports.'));
            }
            final reports = snapshot.data;
            if (reports == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return _tab == 0 ? _home(reports) : _history(reports);
          },
        ),
      },
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              onPressed: _analyse,
              icon: const Icon(Icons.upload_file),
              label: const Text('Analyse CV'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() {
          // A new subscription so the tab starts with current data.
          if (i < 2) _reports = AppScope.of(context).backend.reports();
          _tab = i;
        }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(
            icon: Icon(Icons.lightbulb_outline),
            label: 'Tips',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _home(List<CvReport> reports) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        HeroPanel(
          child: Column(
            children: [
              Text('Hello, ${widget.user.name}', style: text.headlineSmall),
              const Text(
                'Improve your CV before an employer reads it.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (reports.isNotEmpty) ...[
                ScoreRing(reports.first.overall),
                const SizedBox(height: 8),
                const Text('Latest score'),
                const SizedBox(height: 20),
              ],
              FilledButton.icon(
                onPressed: _analyse,
                icon: const Icon(Icons.upload_file),
                label: const Text('Analyse CV'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (reports.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Tap "Analyse CV", choose your PDF and the job you want. '
                'You will get a score, the errors found and suggestions.',
              ),
            ),
          )
        else ...[
          const SectionTitle('Latest report'),
          ReportTile(reports.first),
          if (reports.length > 1) ...[
            const SectionTitle('Your progress'),
            ProgressChart(reports),
          ],
        ],
      ],
    );
  }

  Widget _history(List<CvReport> reports) => reports.isEmpty
      ? const Center(child: Text('No reports yet.'))
      : ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [for (final r in reports) ReportTile(r)],
        );
}

class ReportTile extends StatelessWidget {
  const ReportTile(this.report, {super.key});
  final CvReport report;

  @override
  Widget build(BuildContext context) {
    final d = report.createdAt;
    return Card(
      child: ListTile(
        leading: ScoreRing(report.overall, size: 44),
        title: Text(report.jobTitle),
        subtitle: Text('${report.fileName}\n${d.day}/${d.month}/${d.year}'),
        isThreeLine: true,
        trailing: Icon(report.paid ? Icons.lock_open : Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ReportScreen(reportId: report.id),
          ),
        ),
      ),
    );
  }
}

class _TipsTab extends StatelessWidget {
  const _TipsTab();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      for (final entry in cvTips.entries)
        Card(
          child: ExpansionTile(
            title: Text(entry.key),
            childrenPadding: const EdgeInsets.all(16),
            children: [BulletList(entry.value)],
          ),
        ),
    ],
  );
}
