import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/backend.dart';
import '../state/app_scope.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';
import 'corrected_cv_screen.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.reportId,
    required this.preview,
  });
  final String reportId, preview;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _started = false;
  String _price = '';

  Future<void> _start() async {
    final backend = AppScope.of(context).backend;
    final payment = await backend.startPayment(widget.reportId);
    if (!mounted) return;
    if (payment.alreadyPaid) return _openCv();
    final url = payment.approveUrl;
    if (url != null &&
        !await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        )) {
      throw BackendException('Could not open PayPal.');
    }
    if (mounted) {
      setState(() {
        _started = true;
        _price = payment.price;
      });
    }
  }

  Future<void> _verify() async {
    final paid = await AppScope.of(context).backend
        .confirmPayment(widget.reportId);
    if (!mounted) return;
    if (!paid) {
      throw BackendException(
        'Payment not confirmed yet. Finish it in PayPal, then try again.',
      );
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PaymentSuccessScreen(reportId: widget.reportId),
      ),
    );
  }

  void _openCv() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => CorrectedCvScreen(reportId: widget.reportId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final demo = AppScope.of(context).backend.isDemo;
    return GlowScaffold(
      appBar: AppBar(title: const Text('Unlock corrected CV')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HeroPanel(
            child: Column(
              children: [
                const Icon(Icons.lock_open, size: 44),
                const SizedBox(height: 8),
                Text(
                  _price.isEmpty ? 'Your corrected CV' : _price,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text('One payment unlocks this report.'),
              ],
            ),
          ),
          const SectionTitle('Preview'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('${widget.preview}...'),
            ),
          ),
          const SectionTitle('What you get'),
          const BulletList([
            'Corrected grammar, spelling and wording',
            'Two PDF designs you can edit before downloading',
            'Side-by-side view of your original text',
          ], icon: Icons.check),
          const SizedBox(height: 16),
          if (demo)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Demo mode: no money is charged.'),
            ),
          BusyButton(
            label: demo ? 'Simulate payment' : 'Pay with PayPal',
            icon: Icons.payment,
            onPressed: demo ? _verify : _start,
          ),
          if (_started) ...[
            const SizedBox(height: 16),
            const Text('After approving in PayPal, come back here.'),
            const SizedBox(height: 8),
            BusyButton(
              label: 'Verify payment',
              icon: Icons.verified,
              onPressed: _verify,
            ),
          ],
        ],
      ),
    );
  }
}

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, required this.reportId});
  final String reportId;

  @override
  Widget build(BuildContext context) => GlowScaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              HeroPanel(
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.green,
                      child: Icon(Icons.check, size: 40, color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Payment Received!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => CorrectedCvScreen(reportId: reportId),
                    ),
                  ),
                  child: const Text('View corrected CV'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
