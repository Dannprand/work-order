import 'package:flutter/material.dart';

import '../shared/branding.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onSignIn});

  final ValueChanged<String> onSignIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _signIn(String email) {
    FocusScope.of(context).unfocus();
    widget.onSignIn(email);
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _signIn(_email.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(22),
            children: [
              brandBanner('Helpdesk', 'Pusat layanan work order internal'),
              const SizedBox(height: 24),
              Card(
                color: Colors.white,
                elevation: 0,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        pageHeading('Masuk'),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email kerja',
                            prefixIcon: Icon(Icons.alternate_email),
                          ),
                          validator: (value) =>
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(value?.trim() ?? '')
                              ? null
                              : 'Masukkan alamat email yang valid.',
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          obscureText: _hidePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: 'Kata sandi demo',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? 'Tampilkan kata sandi'
                                  : 'Sembunyikan kata sandi',
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                            ),
                          ),
                          validator: (value) => (value?.trim().isEmpty ?? true)
                              ? 'Isi kata sandi contoh.'
                              : null,
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _submit,
                          child: const Text('Masuk'),
                        ),
                        TextButton(
                          onPressed: () => _signIn('staf@example.com'),
                          child: const Text('Jelajahi akun demo'),
                        ),
                        const Text(
                          'Demo lokal. Gunakan data contoh.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
