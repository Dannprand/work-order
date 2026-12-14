import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/api_mapping.dart';
import '../request/request_page_shell.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';

final _nikPattern = RegExp(r'^[A-Za-z0-9]{3,30}$');
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? _required(String? value, String message) =>
    (value?.trim().isEmpty ?? true) ? message : null;

String? _validPassword(String? value) =>
    (value?.length ?? 0) < 8 ? 'Minimal 8 karakter.' : null;

/// Galat server: 422 tampil di isiannya sendiri, galat lain di bawah form.
mixin _ServerErrors<T extends StatefulWidget> on State<T> {
  Map<String, List<String>> _fieldErrors = const {};
  String? _formError;

  /// Isian di layar ini; galat untuk field lain tampil di bawah form.
  Set<String> get serverFields;

  String? errorFor(String field) => _fieldErrors[field]?.firstOrNull;

  void clearErrors() {
    if (_fieldErrors.isEmpty && _formError == null) return;
    setState(() {
      _fieldErrors = const {};
      _formError = null;
    });
  }

  /// Menjalankan [action] dengan overlay proses. [describe] boleh mengganti
  /// pesan untuk status tertentu. Mengembalikan true bila berhasil.
  Future<bool> submit(
    Future<void> Function() action, {
    String? Function(ApiException error)? describe,
  }) async {
    FocusScope.of(context).unfocus();
    ApiException? failure;
    await ProcessingActions.run(context, () async {
      try {
        await action();
      } on ApiException catch (e) {
        failure = e;
      }
    });
    final error = failure;
    if (!mounted) return false;
    if (error == null) return true;
    setState(() {
      _fieldErrors = error.errors;
      _formError = error.errors.keys.any(serverFields.contains)
          ? null
          : describe?.call(error) ?? error.message;
    });
    return false;
  }

  Widget formError() => _formError == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Semantics(
            liveRegion: true,
            child: Text(
              _formError!,
              style: AppText.meta.copyWith(color: danger),
            ),
          ),
        );

  InputDecoration fieldFor(String label, String field, {String? hint}) =>
      fieldStyle(label, hint: hint).copyWith(errorText: errorFor(field));
}

Widget _formList(List<Widget> children) => ListView(
  padding: const EdgeInsets.fromLTRB(pageInset, 16, pageInset, 24),
  children: children,
);

// ---------------------------------------------------------------------------
// Daftar akun
// ---------------------------------------------------------------------------

/// Daftar akun mandiri: data diri, lalu kode dari email dan kata sandi.
/// Setelah berhasil, pengguna langsung masuk lewat [onSignIn].
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key, required this.api, required this.onSignIn});

  final ApiClient api;
  final Future<void> Function(Json user) onSignIn;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with _ServerErrors<RegisterPage> {
  final _detailsForm = GlobalKey<FormState>();
  final _codeForm = GlobalKey<FormState>();
  final _nik = TextEditingController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// Null selama langkah pertama.
  RegisterCode? _sent;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  @override
  Set<String> get serverFields => _sent == null
      ? const {'username', 'name', 'email'}
      : const {'code', 'password'};

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final controller in [
      _nik,
      _name,
      _email,
      _code,
      _password,
      _confirm,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _startResendTimer(Duration wait) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = wait.inSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendSeconds <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds--);
    });
  }

  Future<void> _sendCode() async {
    if (_sent == null && !_detailsForm.currentState!.validate()) return;
    late Json json;
    final ok = await submit(
      () async => json = await widget.api.sendRegisterCode(
        username: _nik.text.trim(),
        name: _name.text.trim(),
        email: _email.text.trim(),
      ),
      describe: (error) => switch (error.statusCode) {
        403 =>
          'Pendaftaran mandiri tidak tersedia. Akun dibuat dari data '
              'karyawan; hubungi unit Teknologi Informasi.',
        503 => 'Email kode gagal dikirim. Coba lagi beberapa saat lagi.',
        _ => null,
      },
    );
    if (!ok) return;
    final sent = registerCodeFromJson(json, email: _email.text.trim());
    setState(() => _sent = sent);
    _startResendTimer(sent.resendIn);
  }

  Future<void> _register() async {
    if (!_codeForm.currentState!.validate()) return;
    await submit(() async {
      final json = await widget.api.register(
        email: _sent!.email,
        code: _code.text.trim(),
        password: _password.text,
      );
      // Halaman ini diganti sesi masuk; tidak ada yang perlu dilakukan lagi.
      await widget.onSignIn(json['user'] as Json);
    });
  }

  void _editDetails() {
    _resendTimer?.cancel();
    clearErrors();
    setState(() {
      _sent = null;
      _resendSeconds = 0;
      _code.clear();
    });
  }

  Widget _detailsStep() => Form(
    key: _detailsForm,
    onChanged: clearErrors,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Isi data diri Anda. Kode verifikasi dikirim ke email.',
          style: AppText.meta,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _nik,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.next,
          style: AppText.field,
          decoration: fieldFor('NIK', 'username'),
          validator: (value) => _nikPattern.hasMatch(value?.trim() ?? '')
              ? null
              : 'NIK berisi 3–30 huruf atau angka.',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _name,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          style: AppText.field,
          decoration: fieldFor('Nama lengkap', 'name'),
          validator: (value) => _required(value, 'Isi nama lengkap.'),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _sendCode(),
          style: AppText.field,
          decoration: fieldFor('Email', 'email'),
          validator: (value) => _emailPattern.hasMatch(value?.trim() ?? '')
              ? null
              : 'Isi email yang valid.',
        ),
        formError(),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _sendCode,
          style: primaryButton(),
          child: const Text('Kirim kode verifikasi'),
        ),
      ],
    ),
  );

  Widget _codeStep(RegisterCode sent) => Form(
    key: _codeForm,
    onChanged: clearErrors,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Kode 6 angka dikirim ke ${sent.email}. '
          'Berlaku ${sent.expiresIn.inMinutes} menit.',
          style: AppText.meta,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _code,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          textInputAction: TextInputAction.next,
          maxLength: 6,
          style: AppText.field,
          decoration: fieldFor('Kode verifikasi', 'code'),
          validator: (value) => RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
              ? null
              : 'Isi 6 angka kode dari email.',
        ),
        const SizedBox(height: 4),
        TextFormField(
          controller: _password,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.next,
          style: AppText.field,
          decoration: fieldFor('Kata sandi baru', 'password'),
          validator: _validPassword,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _confirm,
          obscureText: true,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _register(),
          style: AppText.field,
          decoration: fieldStyle('Ulangi kata sandi'),
          validator: (value) =>
              value == _password.text ? null : 'Kata sandi tidak sama.',
        ),
        formError(),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _register,
          style: primaryButton(),
          child: const Text('Daftar dan masuk'),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: _resendSeconds > 0 ? null : _sendCode,
                child: Text(
                  _resendSeconds > 0
                      ? 'Kirim ulang ($_resendSeconds dtk)'
                      : 'Kirim ulang kode',
                ),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: _editDetails,
                child: const Text('Ubah data diri'),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Daftar akun',
    body: _formList([
      switch (_sent) {
        null => _detailsStep(),
        final sent => _codeStep(sent),
      },
    ]),
  );
}

// ---------------------------------------------------------------------------
// Lupa kata sandi
// ---------------------------------------------------------------------------

/// Meminta tautan reset ke email. Balasan server selalu sama, jadi
/// aplikasi tidak tahu apakah akunnya ada.
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage>
    with _ServerErrors<ForgotPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  bool _sent = false;

  @override
  Set<String> get serverFields => const {'login'};

  @override
  void dispose() {
    _login.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    final ok = await submit(
      () => widget.api.forgotPassword(_login.text.trim()),
    );
    if (ok) setState(() => _sent = true);
  }

  void _openReset() => pushPage(context, ResetPasswordPage(api: widget.api));

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Lupa kata sandi',
    body: _formList([
      if (_sent) ...[
        const Text('Periksa email Anda', style: AppText.intro),
        const SizedBox(height: 8),
        const Text(
          'Bila akun aktif dan punya email, tautan untuk mengatur ulang kata '
          'sandi sudah dikirim. Tautan berlaku 60 menit.',
          style: AppText.body,
        ),
        const SizedBox(height: 8),
        const Text(
          'Buka tautannya di browser HP, atau tempelkan tautannya di '
          'aplikasi ini.',
          style: AppText.meta,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _openReset,
          style: primaryButton(),
          child: const Text('Tempel tautan dari email'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Kembali ke login'),
        ),
      ] else
        Form(
          key: _form,
          onChanged: clearErrors,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Masukkan NIK atau email akun Anda. Tautan untuk mengatur '
                'ulang kata sandi dikirim ke email.',
                style: AppText.meta,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _login,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _send(),
                style: AppText.field,
                decoration: fieldFor('NIK atau email', 'login'),
                validator: (value) => _required(value, 'Isi NIK atau email.'),
              ),
              formError(),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _send,
                style: primaryButton(),
                child: const Text('Kirim tautan'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _openReset,
                child: const Text('Sudah punya tautan dari email?'),
              ),
            ],
          ),
        ),
    ]),
  );
}

/// Kata sandi baru dari tautan email yang ditempel. Aplikasi belum
/// membuka tautan itu langsung (deep link).
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key, required this.api});

  final ApiClient api;

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage>
    with _ServerErrors<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _link = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  Set<String> get serverFields => const {'token', 'email', 'password'};

  @override
  void dispose() {
    _link.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  /// Tautan salah atau kedaluwarsa dilaporkan server di `token`/`email`,
  /// keduanya berasal dari isian tautan.
  String? get _linkError => errorFor('token') ?? errorFor('email');

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final link = resetLinkFromText(_link.text)!;
    final ok = await submit(
      () => widget.api.resetPassword(
        resetToken: link.token,
        email: link.email,
        password: _password.text,
      ),
    );
    if (!ok || !mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    showMessage(context, 'Kata sandi diubah. Silakan masuk kembali.');
  }

  @override
  Widget build(BuildContext context) => RequestPageShell(
    title: 'Atur ulang kata sandi',
    body: _formList([
      Form(
        key: _form,
        onChanged: clearErrors,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Salin tautan dari email lalu tempel di sini. Setelah diubah, '
              'semua perangkat keluar dan Anda perlu masuk lagi.',
              style: AppText.meta,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _link,
              keyboardType: TextInputType.url,
              minLines: 1,
              maxLines: 3,
              style: AppText.field,
              decoration: fieldStyle('Tautan dari email')
                  .copyWith(errorText: _linkError, errorMaxLines: 2),
              validator: (value) => resetLinkFromText(value ?? '') == null
                  ? 'Tempel tautan lengkap dari email.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.newPassword],
              textInputAction: TextInputAction.next,
              style: AppText.field,
              decoration: fieldFor('Kata sandi baru', 'password'),
              validator: _validPassword,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
              style: AppText.field,
              decoration: fieldStyle('Ulangi kata sandi'),
              validator: (value) =>
                  value == _password.text ? null : 'Kata sandi tidak sama.',
            ),
            formError(),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _save,
              style: primaryButton(),
              child: const Text('Simpan kata sandi'),
            ),
          ],
        ),
      ),
    ]),
  );
}
