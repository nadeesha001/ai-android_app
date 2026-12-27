import 'package:material_ui/material_ui.dart';

import '../state/app_scope.dart';
import '../utils/validators.dart';
import '../widgets/common.dart';
import '../widgets/futuristic.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _registering = false;
  bool _hidden = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final backend = AppScope.of(context).backend;
    final email = _email.text.trim();
    if (_registering) {
      await backend.register(_name.text.trim(), email, _password.text);
    } else {
      await backend.signIn(email, _password.text);
    }
  }

  Future<void> _reset() async {
    final invalid = validateEmail(_email.text);
    if (invalid != null) return showMessage(context, invalid);
    try {
      await AppScope.of(context).backend.resetPassword(_email.text.trim());
      if (mounted) {
        showMessage(
          context,
          'If that account exists, a reset link has been sent.',
        );
      }
    } catch (e) {
      if (mounted) showMessage(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final demo = AppScope.of(context).backend.isDemo;
    return GlowScaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HeroPanel(
                      child: Column(
                        children: [
                          const CircleAvatar(
                            radius: 42,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.flight_takeoff,
                              size: 42,
                              color: Color(0xFFB62C12),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'CareerPilot AI',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          Text(
                            _registering
                                ? 'Create your account'
                                : 'Sign in to continue',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    if (demo)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          'Demo mode: use any email. Nothing is saved or sent.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    const SizedBox(height: 24),
                    if (_registering) ...[
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Full name',
                        ),
                        validator: validateName,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: validateEmail,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: _hidden,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        suffixIcon: IconButton(
                          tooltip: _hidden ? 'Show password' : 'Hide password',
                          icon: Icon(
                            _hidden ? Icons.visibility : Icons.visibility_off,
                          ),
                          onPressed: () => setState(() => _hidden = !_hidden),
                        ),
                      ),
                      validator: validatePassword,
                    ),
                    const SizedBox(height: 20),
                    BusyButton(
                      label: _registering ? 'Register' : 'Sign in',
                      icon: Icons.login,
                      onPressed: _submit,
                    ),
                    if (!_registering)
                      TextButton(
                        onPressed: _reset,
                        child: const Text('Forgot password?'),
                      ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _registering = !_registering),
                      child: Text(
                        _registering
                            ? 'I already have an account'
                            : 'Create a new account',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
