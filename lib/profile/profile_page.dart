import 'package:flutter/material.dart';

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

  Future<void> _edit(BuildContext context, ProfileAttribute attribute) async {
    final value = await showSheet<String>(
      context,
      _ProfileEditSheet(
        attribute: attribute,
        initialValue: attributes[attribute] ?? '',
      ),
    );
    if (context.mounted && value != null) {
      await ProcessingActions.run(
        context,
        () => controller.updateProfile(attribute, value),
      );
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
          const SectionTitle('Informasi pribadi'),
          Panel(
            children: [
              for (final field in const [
                ProfileAttribute.name,
                ProfileAttribute.email,
                ProfileAttribute.phone,
              ])
                PanelRow(
                  icon: field.icon,
                  title: field.label,
                  subtitle: switch (attributes[field]) {
                    null || '' => 'Belum diisi',
                    final value => value,
                  },
                  onTap: () => _edit(context, field),
                ),
            ],
          ),
          const SectionTitle('Lainnya'),
          Panel(
            children: [
              PanelRow(
                icon: Icons.inventory_2_outlined,
                title: 'Peminjaman saya',
                onTap: () =>
                    pushPage(context, MyLoansPage(controller: controller)),
              ),
              PanelRow(
                icon: Icons.menu_book_outlined,
                title: 'Panduan',
                onTap: () => pushPage(context, const FaqPage()),
              ),
              PanelRow(
                icon: Icons.notifications_none_rounded,
                title: 'Pengaturan notifikasi',
                onTap: () =>
                    pushPage(context, const NotificationSettingsPage()),
              ),
              PanelRow(
                icon: Icons.info_outline_rounded,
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

class _ProfileEditSheet extends StatefulWidget {
  const _ProfileEditSheet({
    required this.attribute,
    required this.initialValue,
  });

  final ProfileAttribute attribute;
  final String initialValue;

  @override
  State<_ProfileEditSheet> createState() => _ProfileEditSheetState();
}

class _ProfileEditSheetState extends State<_ProfileEditSheet> {
  final _formKey = GlobalKey<FormState>();
  var _savedValue = '';

  void _save() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    Navigator.pop(context, _savedValue);
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    surfaceKey: const ValueKey('profile-edit-sheet'),
    title: 'Edit ${widget.attribute.label.toLowerCase()}',
    subtitle: 'Perbarui informasi profil Anda.',
    children: [
      Form(
        key: _formKey,
        child: TextFormField(
          key: const ValueKey('profile-edit-field'),
          autofocus: true,
          initialValue: widget.initialValue,
          keyboardType: widget.attribute.keyboard,
          textCapitalization: widget.attribute.keyboard == TextInputType.text
              ? TextCapitalization.words
              : TextCapitalization.none,
          textInputAction: TextInputAction.done,
          maxLength: widget.attribute == ProfileAttribute.email ? 254 : 80,
          style: AppText.field,
          decoration: fieldStyle(widget.attribute.label),
          validator: widget.attribute.validate,
          onSaved: (value) => _savedValue = value?.trim() ?? '',
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      const SizedBox(height: 18),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: secondaryButton(muted),
              child: const Text('Batal'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: _save,
              style: primaryButton(),
              child: const Text('Simpan'),
            ),
          ),
        ],
      ),
    ],
  );
}

/// Kartu identitas. Unit dan jabatan ditetapkan admin, jadi hanya dibaca.
class _Identity extends StatelessWidget {
  const _Identity({required this.name, this.unit, this.role});

  final String name;
  final String? unit;
  final String? role;

  String get _initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  Widget _fact(String label, String? value) => Expanded(
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xffc7daf2), fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            value == null || value.isEmpty ? 'Belum diisi' : value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: navy,
      borderRadius: BorderRadius.circular(AppRadius.overview),
    ),
    child: Column(
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white,
              foregroundColor: navy,
              child: ExcludeSemantics(
                child: Text(
                  _initials,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 30, color: Color(0x33ffffff)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fact('Unit kerja', unit),
            const SizedBox(width: 12),
            _fact('Jabatan', role),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 14, color: Color(0xffc7daf2)),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'Unit kerja dan jabatan diatur oleh admin.',
                style: TextStyle(color: Color(0xffc7daf2), fontSize: 11),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
