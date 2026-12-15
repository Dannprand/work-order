import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../shared/branding.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';
import 'account_pages.dart';
import 'auth_scaffold.dart';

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

  // Gambar gedung mengambil porsi lebih besar di Login, karena ini layar
  // pertama yang dilihat; halaman akun lain memakai gambar yang lebih pendek.
  @override
  Widget build(BuildContext context) => AuthScaffold(
    heroFraction: 0.38,
    showBack: false,
    children: [_buildForm(context), const _LoginFooter()],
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

class _FormBrand extends StatelessWidget {
  const _FormBrand();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      // Tempat mendarat logo putih dari Splash (Hero), kini berwarna asli.
      const AppLogo(size: 44),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Login',
                style: AppText.figure.copyWith(fontSize: 26),
              ),
            ),
            const Text('Ciputra Hospital Helpdesk', style: AppText.meta),
          ],
        ),
      ),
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
