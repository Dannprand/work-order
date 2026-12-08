import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../shared/branding.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onSignIn});

  final ValueChanged<String> onSignIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Akun sementara untuk mockup lokal.
  static const _demoEmail = 'demo@example.com';
  static const _demoPassword = '1';

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  String? _credentialsError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final email = _email.text.trim().toLowerCase();
    if (email != _demoEmail || _password.text != _demoPassword) {
      setState(() => _credentialsError = 'Email atau kata sandi salah.');
      return;
    }

    FocusScope.of(context).unfocus();
    await ProcessingActions.run(context, () => widget.onSignIn(email));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(decoration: helpdeskBackground),
        SafeArea(
          child: Column(
            children: [
              const Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, 4),
                  child: AppLogo(),
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 424),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Ilustrasi di panel biru muda, lalu sapaan besar
                          // rata kiri dan formulir di kartu putih (Wise).
                          DecoratedBox(
                            decoration: ShapeDecoration(
                              color: softBlue.withValues(alpha: 0.6),
                              shape: panelShape(),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Center(child: _HelpdeskIllustration()),
                            ),
                          ),
                          const SizedBox(height: 22),
                          _buildForm(context),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const _LoginFooter(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildForm(BuildContext context) => Form(
    key: _formKey,
    onChanged: () {
      if (_credentialsError != null) {
        setState(() => _credentialsError = null);
      }
    },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FormBrand(),
        const SizedBox(height: 18),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          style: AppText.field,
          decoration: _fieldDecoration('Email', Icons.mail_outline),
          validator: (value) =>
              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                  .hasMatch(value?.trim() ?? '')
              ? null
              : 'Masukkan alamat email yang valid.',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _password,
          obscureText: _hidePassword,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          style: AppText.field,
          decoration: _fieldDecoration('Kata sandi', Icons.lock_outline)
              .copyWith(
                suffixIcon: IconButton(
                  tooltip: _hidePassword
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  iconSize: 18,
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                ),
              ),
          validator: (value) =>
              (value?.trim().isEmpty ?? true) ? 'Isi kata sandi contoh.' : null,
        ),
        if (_credentialsError case final error?) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppText.meta.copyWith(color: danger),
            ),
          ),
        ],
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _submit,
          style: primaryButton(),
          child: const Text('Masuk'),
        ),
      ],
    ),
  );
}

/// Isian Login memakai gaya isian standar ditambah ikon jenis isian.
InputDecoration _fieldDecoration(String label, IconData icon) =>
    fieldStyle(label).copyWith(
      prefixIcon: Icon(icon, size: 18),
      prefixIconColor: muted,
      suffixIconColor: muted,
    );

class _HelpdeskIllustration extends StatelessWidget {
  const _HelpdeskIllustration();

  @override
  Widget build(BuildContext context) => Lottie.asset(
    'assets/animations/Help desk - transparent.lottie',
    width: 208,
    height: 208,
    fit: BoxFit.contain,
    repeat: true,
    animate: !MediaQuery.disableAnimationsOf(context),
  );
}

class _FormBrand extends StatelessWidget {
  const _FormBrand();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Login',
        style: TextStyle(
          fontFamily: appFont,
          fontSize: 30,
          fontWeight: FontWeight.w600,
          color: ink,
          // Tracking -0.015em: Manrope sudah rapat.
          letterSpacing: -0.45,
          height: 1.12,
        ),
      ),
      SizedBox(height: 6),
      Text(
        'Masuk dengan akun kerja untuk membuat dan mengikuti tiket.',
        style: AppText.bodySmall,
      ),
    ],
  );
}

class _LoginFooter extends StatelessWidget {
  const _LoginFooter();

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: 404),
    child: const Padding(
      padding: EdgeInsets.fromLTRB(28, 0, 28, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(height: 1, color: ticketLine),
          SizedBox(height: 10),
          Text(
            'Version 1.0.0',
            textAlign: TextAlign.center,
            style: AppText.caption,
          ),
        ],
      ),
    ),
  );
}
