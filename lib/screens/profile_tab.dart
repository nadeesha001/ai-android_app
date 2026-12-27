import 'package:material_ui/material_ui.dart';

import '../services/backend.dart';
import '../state/app_scope.dart';
import '../widgets/common.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key, required this.user});
  final AppUser user;

  Future<void> _delete(BuildContext context) async {
    final backend = AppScope.of(context).backend;
    final password = await showDialog<String>(
      context: context,
      builder: (_) => _DeleteDialog(requiresPassword: user.hasPasswordProvider),
    );
    if (password == null || !context.mounted) return;
    try {
      await backend.deleteAccount(password);
    } on BackendException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(user.name),
          subtitle: Text(user.email),
        ),
        const SectionTitle('Privacy'),
        const Text(
          'Your CV is uploaded to our server and analysed by the Google Gemini API. '
          'You can delete any report, or your whole account, at any time. '
          'Payment records are kept for accounting.',
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: scope.backend.signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
        TextButton(
          onPressed: () => _delete(context),
          child: const Text('Delete my account and data'),
        ),
      ],
    );
  }
}

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog({required this.requiresPassword});

  final bool requiresPassword;

  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Delete account?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.requiresPassword
              ? 'This permanently removes your CVs and reports.'
              : 'This permanently removes your CVs and reports. You will be asked to verify with Google.',
        ),
        if (widget.requiresPassword) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm password'),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(
          context,
          widget.requiresPassword ? _password.text : '',
        ),
        child: const Text('Delete'),
      ),
    ],
  );
}
