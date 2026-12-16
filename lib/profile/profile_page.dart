import 'package:flutter/material.dart';

import '../admin/admin_pages.dart';
import '../api/api_client.dart';
import '../facility/facility_jobs_page.dart';
import '../inventory/facility_inventory_pages.dart';
import '../loan/loan_pages.dart';
import '../more/more_pages.dart';
import '../request/request_model.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/processing_loading.dart';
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

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) => HelpdeskPageFrame(
      title: 'Profil',
      selectedTab: 3,
      controller: controller,
      onNavigate: onNavigate,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(pageInset, 4, pageInset, 24),
        children: [
          _Identity(
            name: attributes[ProfileAttribute.name]!,
            unit: attributes[ProfileAttribute.unit],
            role: attributes[ProfileAttribute.role],
          ),
          const SizedBox(height: 18),
          _Stats(
            tickets: controller.requests.where((t) => t.isRunning).length,
            tasks: controller.assignedTickets.where((t) => t.isRunning).length,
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
          const SectionTitle('Lainnya'),
          Panel(
            children: [
              PanelRow(
                icon: Icons.inventory_2_outlined,
                iconColor: success,
                title: 'Peminjaman saya',
                onTap: () =>
                    pushPage(context, MyLoansPage(controller: controller)),
              ),
              if (controller.isItStaff)
                PanelRow(
                  icon: Icons.devices_other_outlined,
                  iconColor: accentBlue,
                  title: 'Inventaris IT',
                  onTap: () => pushPage(
                    context,
                    AssetInventoryPage(controller: controller),
                  ),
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

/// Mengubah email lewat server. Server meminta kata sandi saat ini, jadi
/// galatnya ditampilkan di lembar ini tanpa menutupnya.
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
        decoration: const ShapeDecoration(
          color: pageSurface,
          shape: StadiumBorder(),
        ),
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
    color: blue,
    elevation: cardElevation,
    shadowColor: cardShadow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(AppRadius.card),
        topRight: Radius.circular(48),
        bottomLeft: Radius.circular(AppRadius.card),
        bottomRight: Radius.circular(AppRadius.card),
      ),
    ),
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

/// Tiga angka aktivitas yang sedang berjalan, dari data controller.
class _Stats extends StatelessWidget {
  const _Stats({
    required this.tickets,
    required this.tasks,
    required this.loans,
  });

  final int tickets;
  final int tasks;
  final int loans;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final (label, value, icon, color, tint) in [
          ('Tiket berjalan', tickets, Icons.outbox_rounded, blue, softBlue),
          (
            'Tugas aktif',
            tasks,
            Icons.assignment_rounded,
            apricotInk,
            apricotTint,
          ),
          ('Dipinjam', loans, Icons.inventory_2_rounded, success, successTint),
        ])
          Expanded(
            child: MergeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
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
      ],
    ),
  );
}
