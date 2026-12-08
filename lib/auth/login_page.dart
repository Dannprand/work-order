import 'dart:math' as math;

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

  // Form langsung berada di atas lembar isi; hanya bidang input yang putih.
  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: helpdeskBackground,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewportHeight = constraints.maxHeight;
          final headerHeight = math.max(220.0, viewportHeight * 0.5);
          final sheetHeight = math.max(0.0, viewportHeight - headerHeight);
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewportHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: headerHeight,
                    // Logo menumpuk di pojok kiri atas ilustrasi agar tidak
                    // memakan satu baris sendiri.
                    child: const CurvedHeader(
                      padding: EdgeInsets.fromLTRB(pageInset, 8, pageInset, 4),
                      child: Stack(
                        children: [
                          Center(child: _HelpdeskIllustration()),
                          AppLogo(size: 34, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: sheetHeight),
                    child: HeaderSheet(
                      child: SafeArea(
                        top: false,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 424),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                pageInset,
                                24,
                                pageInset,
                                0,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    // Tanpa kartu, jadi cukup sedikit inset tambahan.
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: _buildForm(context),
                                  ),
                                  const _LoginFooter(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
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
        const SizedBox(height: 16),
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
            child: Text(error, style: AppText.meta.copyWith(color: danger)),
          ),
        ],
        const SizedBox(height: 16),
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
    width: 150,
    height: 150,
    fit: BoxFit.contain,
    repeat: true,
    animate: !MediaQuery.disableAnimationsOf(context),
  );
}

class _FormBrand extends StatelessWidget {
  const _FormBrand();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Login', style: AppText.figure.copyWith(fontSize: 26)),
      const SizedBox(height: 4),
      const Text('Ciputra Hospital Helpdesk', style: AppText.meta),
    ],
  );
}

class _LoginFooter extends StatelessWidget {
  const _LoginFooter();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      'Version 1.0.0',
      textAlign: TextAlign.center,
      style: AppText.caption,
    ),
  );
}
