import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../api/api_client.dart';
import '../shared/branding.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'account_pages.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.api, required this.onSignIn});

  final ApiClient api;

  /// Menerima objek `user` dari respons login.
  final Future<void> Function(Json user) onSignIn;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _nik = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  String? _credentialsError;

  @override
  void dispose() {
    _nik.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    String? error;
    await ProcessingActions.run(context, () async {
      try {
        final json = await widget.api.login(_nik.text.trim(), _password.text);
        await widget.onSignIn(json['user'] as Json);
      } on ApiException catch (e) {
        // Server membalas 422 berbahasa Inggris untuk NIK/sandi salah atau
        // akun nonaktif; galat lain (jaringan, 429) sudah berbahasa Indonesia.
        error = e.isValidation
            ? 'NIK atau kata sandi salah, atau akun tidak aktif.'
            : e.message;
      }
    });
    if (error != null && mounted) setState(() => _credentialsError = error);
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
          controller: _nik,
          // NIK bisa berisi huruf, jadi bukan keyboard angka.
          keyboardType: TextInputType.visiblePassword,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
          style: AppText.field,
          decoration: _fieldDecoration('NIK', Icons.badge_outlined),
          validator: (value) =>
              (value?.trim().isEmpty ?? true) ? 'Isi NIK Anda.' : null,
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
              (value?.isEmpty ?? true) ? 'Isi kata sandi.' : null,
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
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () =>
                    pushPage(context, ForgotPasswordPage(api: widget.api)),
                child: const Text('Lupa kata sandi?'),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: () => pushPage(
                  context,
                  RegisterPage(api: widget.api, onSignIn: widget.onSignIn),
                ),
                child: const Text('Daftar akun'),
              ),
            ),
          ],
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
