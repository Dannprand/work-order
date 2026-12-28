import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../admin/admin_pages.dart';
import '../api/api_client.dart';
import '../facility/facility_jobs_page.dart';
import '../inventory/facility_inventory_pages.dart';
import '../more/more_pages.dart';
import '../request/request_model.dart';
import '../request/all_tickets_page.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/notification_model.dart';
import '../shared/processing_loading.dart';
import '../shared/theme_setting.dart';
import '../shared/ui.dart';
import 'profile_attribute.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.controller,
    required this.onNavigate,
    required this.onSignOut,
  });

  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final VoidCallback onSignOut;

  Map<ProfileAttribute, String> get attributes => controller.profile;

  Future<void> _editEmail(BuildContext context) async {
    final saved = await showSheet<bool>(
      context,
      _EmailEditSheet(controller: controller),
    );
    if (saved == true && context.mounted) {
      showMessage(context, 'Email berhasil diperbarui.');
    }
  }

  /// Jeda memberi waktu mengunci layar atau berpindah aplikasi.
  Future<void> _testNotification(BuildContext context) async {
    final kind = await showSheet<NotificationKind>(
      context,
      SheetFrame(
        title: 'Uji notifikasi',
        subtitle: 'Hanya di mode debug. Muncul 4 detik setelah dipilih.',
        children: [
          Panel(
            children: [
              for (final kind in NotificationKind.values)
                PanelRow(
                  title: kind.label,
                  subtitle: kind.description,
                  onTap: () => Navigator.pop(context, kind),
                ),
            ],
          ),
        ],
      ),
    );
    if (kind == null) return;
    await Future<void>.delayed(const Duration(seconds: 4));
    if (controller.onNotification == null) return;
    if (!controller.debugNotify(kind) && context.mounted) {
      showMessage(context, 'Belum ada data untuk diuji.');
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) => HelpdeskPageFrame(
      title: 'Profil',
      selectedTab: 3,
      controller: controller,
      onNavigate: onNavigate,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          pageInset,
          4,
          pageInset,
          24 + floatingNavSpace(context),
        ),
        children: [
          _Identity(
            name: attributes[ProfileAttribute.name]!,
            unit: attributes[ProfileAttribute.unit],
            role: attributes[ProfileAttribute.role],
          ),
          const SizedBox(height: 18),
          _Stats(
            onOpen: onNavigate,
            tickets: controller.requests.where((t) => t.isRunning).length,
            tasks: controller.isStaff
                ? controller.assignedTickets.where((t) => t.isRunning).length
                : null,
            loans: controller.myLoans
                .where((loan) => loan.status.isOpen)
                .length,
          ),
          const SectionTitle('Informasi pribadi'),
          Panel(
            children: [
              for (final field in const [
                ProfileAttribute.name,
                ProfileAttribute.email,
              ])
                PanelRow(
                  icon: field.icon,
                  title: field.label,
                  subtitle: switch (attributes[field]) {
                    null || '' => 'Belum diisi',
                    final value => value,
                  },
                  onTap: field.isLocked ? null : () => _editEmail(context),
                ),
            ],
          ),
          const SectionTitle('Tampilan'),
          const _ThemePanel(),
          const SectionTitle('Lainnya'),
          Panel(
            children: [
              if (controller.handlesTickets)
                PanelRow(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Semua tiket',
                  onTap: () =>
                      pushPage(context, AllTicketsPage(controller: controller)),
                ),
              if (controller.isFacilityStaff)
                PanelRow(
                  icon: Icons.handyman_outlined,
                  iconColor: success,
                  title: 'Semua work order',
                  onTap: () => pushPage(
                    context,
                    FacilityJobsPage(controller: controller),
                  ),
                ),
              if (controller.isFacilityStaff)
                PanelRow(
                  icon: Icons.domain_outlined,
                  iconColor: success,
                  title: 'Inventaris Building & Facility',
                  onTap: () => pushPage(
                    context,
                    FacilityInventoryPage(controller: controller),
                  ),
                ),
              if (controller.isSuperAdmin) ...[
                PanelRow(
                  icon: Icons.manage_accounts_outlined,
                  iconColor: navy,
                  title: 'Kelola pengguna',
                  onTap: () =>
                      pushPage(context, UsersPage(controller: controller)),
                ),
                PanelRow(
                  icon: Icons.apartment_outlined,
                  iconColor: navy,
                  title: 'Kelola departemen',
                  onTap: () => pushPage(
                    context,
                    DepartmentsPage(controller: controller),
                  ),
                ),
              ],
              PanelRow(
                icon: Icons.menu_book_outlined,
                iconColor: apricotInk,
                title: 'Panduan',
                onTap: () => pushPage(context, const FaqPage()),
              ),
              PanelRow(
                icon: Icons.info_outline_rounded,
                iconColor: muted,
                title: 'Tentang aplikasi',
                onTap: () => pushPage(context, const AboutHelpdeskPage()),
              ),
              if (kDebugMode && controller.onNotification != null)
                PanelRow(
                  icon: Icons.notifications_active_outlined,
                  iconColor: muted,
                  title: 'Uji notifikasi',
                  subtitle: 'Hanya di mode debug',
                  onTap: () => _testNotification(context),
                ),
            ],
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => ProcessingActions.run(context, onSignOut),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Keluar'),
            style: secondaryButton(danger),
          ),
        ],
      ),
    ),
  );
}

/// Sakelar mode gelap. Selama belum disentuh, tema mengikuti HP.
class _ThemePanel extends StatelessWidget {
  const _ThemePanel();

  @override
  Widget build(BuildContext context) {
    final setting = ThemeScope.of(context);
    final followsSystem = setting.value == ThemeMode.system;
    final dark = switch (setting.value) {
      ThemeMode.light => false,
      ThemeMode.dark => true,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    void choose(bool value) =>
        setting.choose(value ? ThemeMode.dark : ThemeMode.light);
    return Panel(
      children: [
        MergeSemantics(
          child: PanelRow(
            icon: Icons.dark_mode_outlined,
            iconColor: navy,
            title: 'Mode gelap',
            subtitle: followsSystem
                ? 'Mengikuti pengaturan HP'
                : 'Dipilih di aplikasi ini',
            trailing: Switch(
              key: const ValueKey('theme-switch'),
              value: dark,
              onChanged: choose,
            ),
            onTap: () => choose(!dark),
          ),
        ),
        if (!followsSystem)
          PanelRow(
            icon: Icons.phone_android_outlined,
            iconColor: muted,
            title: 'Ikuti pengaturan HP',
            onTap: () => setting.choose(ThemeMode.system),
          ),
      ],
    );
  }
}

/// Mengubah email lewat server. Server meminta kata sandi saat ini, jadi
/// kesalahannya ditampilkan di lembar ini tanpa menutupnya.
class _EmailEditSheet extends StatefulWidget {
  const _EmailEditSheet({required this.controller});

  final HelpdeskController controller;

  @override
  State<_EmailEditSheet> createState() => _EmailEditSheetState();
}

class _EmailEditSheetState extends State<_EmailEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(
    text: widget.controller.profile[ProfileAttribute.email],
  );
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  bool _saving = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _emailError = _passwordError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.controller.updateEmail(_email.text.trim(), _password.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _passwordError = e.firstError('current_password');
        _emailError =
            e.firstError('email') ??
            (_passwordError == null ? e.message : null);
      });
    }
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    surfaceKey: const ValueKey('profile-edit-sheet'),
    title: 'Edit email profil',
    children: [
      Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              key: const ValueKey('profile-edit-field'),
              controller: _email,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              maxLength: 254,
              style: AppText.field,
              decoration: fieldStyle(ProfileAttribute.email.label)
                  .copyWith(errorText: _emailError),
              validator: validateEmail,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('profile-password-field'),
              controller: _password,
              obscureText: true,
              textInputAction: TextInputAction.done,
              style: AppText.field,
              decoration: fieldStyle('Kata sandi saat ini')
                  .copyWith(errorText: _passwordError),
              validator: (value) =>
                  (value?.isEmpty ?? true) ? 'Isi kata sandi Anda.' : null,
              onFieldSubmitted: (_) => _save(),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              style: secondaryButton(muted),
              child: const Text('Batal'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: primaryButton(),
              child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
            ),
          ),
        ],
      ),
    ],
  );
}

/// Kepala profil: kartu biru berisi inisial, nama, unit dan jabatan. Unit dan
/// jabatan ditetapkan admin, jadi hanya dibaca.
class _Identity extends StatelessWidget {
  const _Identity({required this.name, this.unit, this.role});

  final String name;
  final String? unit;
  final String? role;

  Widget _pill(String label, String? value, IconData icon) {
    final text = value == null || value.isEmpty ? 'Belum diisi' : value;
    return Semantics(
      label: '$label: $text',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(color: fieldFill, shape: StadiumBorder()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(icon, size: 15, color: blue),
              Flexible(
                child: Text(
                  text,
                  style: AppText.meta.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: deepFill(blue),
    elevation: cardElevation,
    shadowColor: cardShadow,
    shape: raisedShape(AppRadius.overview),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: AppText.figure.copyWith(
              color: Colors.white,
              fontSize: 24,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill('Unit kerja', unit, Icons.apartment_rounded),
              _pill('Jabatan', role, Icons.badge_outlined),
            ],
          ),
        ],
      ),
    ),
  );
}

/// Angka aktivitas yang sedang berjalan, dari data controller. Tiap
/// angka membuka tabnya.
class _Stats extends StatelessWidget {
  const _Stats({
    required this.tickets,
    required this.tasks,
    required this.loans,
    required this.onOpen,
  });

  final int tickets;

  /// Null untuk pemohon, yang tidak punya tab tugas.
  final int? tasks;
  final int loans;
  final void Function(int) onOpen;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final (label, value, icon, color, tint, tab) in [
          ('Tiket berjalan', tickets, Icons.outbox_rounded, blue, softBlue, 1),
          if (tasks case final tasks?)
            (
              'Tugas aktif',
              tasks,
              Icons.assignment_rounded,
              apricotInk,
              apricotTint,
              2,
            ),
          (
            'Dipinjam',
            loans,
            Icons.inventory_2_rounded,
            success,
            successTint,
            4,
          ),
        ])
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                button: true,
                child: Material(
                  color: tint,
                  elevation: cardElevation,
                  shadowColor: cardShadow,
                  shape: raisedShape(AppRadius.card),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onOpen(tab),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Icon(icon, size: 18, color: color),
                          ),
                          const SizedBox(height: 10),
                          CountUp(value, style: AppText.figure),
                          const SizedBox(height: 4),
                          Text(label, style: AppText.meta.copyWith(color: ink)),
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
  );
}
