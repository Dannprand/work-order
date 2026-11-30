import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../shared/branding.dart';

const _loginInk = Color(0xff101c31);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.onSignIn});

  final ValueChanged<String> onSignIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // Akun sementara untuk mockup lokal.
  static const _demoEmail = 'demo@example.com';
  static const _demoPassword = '123456!';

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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final email = _email.text.trim().toLowerCase();
    if (email != _demoEmail || _password.text != _demoPassword) {
      setState(() => _credentialsError = 'Email atau kata sandi salah.');
      return;
    }

    FocusScope.of(context).unfocus();
    widget.onSignIn(email);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        const _LoginBackground(),
        SafeArea(
          child: Column(
            children: [
              const Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(24, 16, 24, 4),
                  child: _AppLogo(),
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
                          const Center(child: _HelpdeskIllustration()),
                          const SizedBox(height: 16),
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
        const SizedBox(height: 24),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          style: const TextStyle(fontSize: 14, color: _loginInk),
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
          style: const TextStyle(fontSize: 14, color: _loginInk),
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
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12,
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: _loginInk,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 52),
            textStyle: Theme.of(context).textTheme.labelLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: Text('Masuk')),
              SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 17),
            ],
          ),
        ),
      ],
    ),
  );
}

InputDecoration _fieldDecoration(String label, IconData icon) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(26),
    borderSide: const BorderSide(color: Color(0xffc1cada)),
  );

  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(fontSize: 13, color: Color(0xff45566e)),
    fillColor: const Color(0xebffffff),
    prefixIcon: Icon(icon, size: 18),
    prefixIconColor: const Color(0xff45566e),
    suffixIconColor: const Color(0xff45566e),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: const BorderSide(color: blue, width: 1.5),
    ),
    errorStyle: const TextStyle(fontSize: 12),
    errorMaxLines: 2,
  );
}

class _LoginBackground extends StatelessWidget {
  const _LoginBackground();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xffd6e9fc), Color(0xfff5faff), Color(0xffcfe6ff)],
        stops: [0, 0.52, 1],
      ),
    ),
  );
}

class _HelpdeskIllustration extends StatelessWidget {
  const _HelpdeskIllustration();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        radius: 0.52,
        colors: [Color(0xffd6e4ff), Color(0x00d6e4ff)],
      ),
    ),
    child: Lottie.asset(
      'assets/animations/Help desk - transparent.lottie',
      width: 208,
      height: 208,
      fit: BoxFit.contain,
      repeat: true,
      animate: !MediaQuery.disableAnimationsOf(context),
    ),
  );
}

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    padding: const EdgeInsets.all(5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xffe0e7f1)),
    ),
    child: Image.asset(
      'assets/images/helpdesk-icon.png',
      excludeFromSemantics: true,
    ),
  );
}

class _FormBrand extends StatelessWidget {
  const _FormBrand();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Text(
        'Ciputra Hospital',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xff45566e),
          height: 1.2,
        ),
      ),
      SizedBox(height: 2),
      Text(
        'Helpdesk',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          fontVariations: [FontVariation.weight(800)],
          color: _loginInk,
          letterSpacing: -0.5,
          height: 1.12,
        ),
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
          Divider(height: 1, color: Color(0xffa8c8e8)),
          SizedBox(height: 10),
          Text(
            'Version 1.0.0',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Color(0xff45566e)),
          ),
        ],
      ),
    ),
  );
}
