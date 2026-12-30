import 'package:flutter/material.dart';

import '../api/api_client.dart';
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
  _LoginError? _error;

  @override
  void dispose() {
    _nik.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    _LoginError? error;
    await ProcessingActions.run(context, () async {
      try {
        final json = await widget.api.login(_nik.text.trim(), _password.text);
        await widget.onSignIn(json['user'] as Json);
      } on ApiException catch (e) {
        error = _LoginError.from(e);
      }
    });
    if (error != null && mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) =>
      AuthScaffold(children: [_buildForm(context), const _LoginFooter()]);

  Widget _buildForm(BuildContext context) => Form(
    key: _formKey,
    onChanged: () {
      if (_error != null) setState(() => _error = null);
    },
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthTitle('Login'),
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
        if (_error case final error?) ...[
          const SizedBox(height: 10),
          _LoginErrorNotice(error),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _submit,
          style: primaryButton(),
          child: const Text('Masuk'),
        ),
        const SizedBox(height: 4),
        AuthLinks(
          left: AuthLink(
            'Lupa kata sandi?',
            onPressed: () =>
                pushPage(context, ForgotPasswordPage(api: widget.api)),
          ),
          right: AuthLink(
            'Daftar akun',
            onPressed: () => pushPage(
              context,
              RegisterPage(api: widget.api, onSignIn: widget.onSignIn),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Penyebab gagal masuk, supaya pengguna tahu apakah isiannya yang perlu
/// diperbaiki, jaringannya, atau servernya.
class _LoginError {
  const _LoginError(this.icon, this.title, this.message);

  /// Server sengaja membalas 422 yang sama untuk NIK tidak terdaftar, sandi
  /// salah, dan akun nonaktif, jadi ketiganya tidak bisa dibedakan di sini.
  factory _LoginError.from(ApiException e) => switch (e.statusCode) {
    422 || 401 => const _LoginError(
      Icons.lock_outline,
      'NIK atau kata sandi salah',
      'Periksa kembali isian Anda. Pesan ini juga muncul bila akun belum '
          'terdaftar atau tidak aktif.',
    ),
    429 => _LoginError(
      Icons.timer_outlined,
      'Terlalu banyak percobaan',
      e.message,
    ),
    null => _LoginError(
      Icons.wifi_off_rounded,
      'Tidak terhubung ke server',
      e.message,
    ),
    final status => _LoginError(
      Icons.cloud_off_outlined,
      'Kesalahan server',
      'Bukan karena NIK atau kata sandi Anda. Coba lagi nanti atau hubungi '
          'ICT (kode $status).',
    ),
  };

  final IconData icon;
  final String title;
  final String message;
}

class _LoginErrorNotice extends StatelessWidget {
  const _LoginErrorNotice(this.error);

  final _LoginError error;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(error.icon, size: 18, color: danger),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                error.title,
                style: AppText.meta.copyWith(
                  color: danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(error.message, style: AppText.meta.copyWith(color: danger)),
            ],
          ),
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

class _LoginFooter extends StatelessWidget {
  const _LoginFooter();

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: 4),
    child: Text(
      'Version 1.0.0',
      textAlign: TextAlign.center,
      style: AppText.caption,
    ),
  );
}
