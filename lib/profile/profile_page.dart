import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
import '../loan/loan_pages.dart';
import '../more/more_pages.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart' show Panel, PanelRow, SectionTitle, pushPage;
import '../request/request_model.dart';
import 'profile_attribute.dart';

const _border = Color(0xffdce9f6);
const _muted = Color(0xff4c6380);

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

  void _update(ProfileAttribute attribute, String value) =>
      controller.updateProfile(attribute, value);

  Future<void> _edit(BuildContext context, ProfileAttribute attribute) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _ProfileEditSheet(
        attribute: attribute,
        initialValue: attributes[attribute] ?? '',
        onSave: (value) => Navigator.pop(sheetContext, value),
      ),
    );
    if (context.mounted && value != null) {
      await ProcessingActions.run(context, () => _update(attribute, value));
    }
  }

  Widget _section(
    BuildContext context,
    String title,
    List<ProfileAttribute> fields,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          title,
          style: const TextStyle(
            color: navy,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      Material(
        color: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (index, field) in fields.indexed) ...[
              if (index > 0)
                const Divider(
                  height: 1,
                  indent: 57,
                  endIndent: 14,
                  color: _border,
                ),
              ListTile(
                onTap: field.isLocked ? null : () => _edit(context, field),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 3,
                ),
                leading: _AttributeIcon(icon: field.icon),
                title: Text(
                  field.label,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(switch (attributes[field]) {
                  null || '' => 'Belum diisi',
                  final value => value,
                }, style: const TextStyle(color: _muted, fontSize: 11)),
                trailing: Icon(
                  field.isLocked
                      ? Icons.lock_outline_rounded
                      : Icons.chevron_right_rounded,
                  size: 19,
                  color: _muted,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) => HelpdeskPageFrame(
      title: 'Profil',
      selectedTab: 3,
      controller: controller,
      onNavigate: onNavigate,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 16),
        children: [
          _Identity(
            name: attributes[ProfileAttribute.name]!,
            unit: attributes[ProfileAttribute.unit],
            role: attributes[ProfileAttribute.role],
          ),
          const SizedBox(height: 18),
          _section(context, 'Informasi pribadi', [
            ProfileAttribute.name,
            ProfileAttribute.email,
            ProfileAttribute.phone,
          ]),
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
          const SizedBox(height: 20),
          Center(
            child: TextButton.icon(
              onPressed: () => ProcessingActions.run(context, onSignOut),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xffa63333),
                minimumSize: const Size(0, 44),
              ),
            ),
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
    required this.onSave,
  });

  final ProfileAttribute attribute;
  final String initialValue;
  final ValueChanged<String> onSave;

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
    widget.onSave(_savedValue);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          child: Container(
            key: const ValueKey('profile-edit-sheet'),
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Edit ${widget.attribute.label.toLowerCase()}',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      color: _muted,
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    'Perbarui informasi profil Anda.',
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 18),
                Form(
                  key: _formKey,
                  child: TextFormField(
                    key: const ValueKey('profile-edit-field'),
                    autofocus: true,
                    initialValue: widget.initialValue,
                    keyboardType: widget.attribute.keyboard,
                    textCapitalization:
                        widget.attribute.keyboard == TextInputType.text
                        ? TextCapitalization.words
                        : TextCapitalization.none,
                    textInputAction: TextInputAction.done,
                    maxLength: widget.attribute == ProfileAttribute.email
                        ? 254
                        : 80,
                    style: const TextStyle(fontSize: 14, color: ink),
                    decoration: InputDecoration(
                      labelText: widget.attribute.label,
                      counterText: '',
                      errorMaxLines: 2,
                      labelStyle: const TextStyle(fontSize: 12, color: _muted),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 15,
                      ),
                      filled: true,
                      fillColor: const Color(0xfffbfdff),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xff2f70b6),
                          width: 1.5,
                        ),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xffc2413b)),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xffc2413b)),
                      ),
                    ),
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
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _muted,
                          side: const BorderSide(color: _border),
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xff2f70b6),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xffdceeff), fontSize: 11),
        ),
        Text(
          value == null || value.isEmpty ? 'Belum diisi' : value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [navy, Color(0xff2f70b6)],
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.white,
              foregroundColor: navy,
              child: ExcludeSemantics(
                child: Text(
                  _initials,
                  style: const TextStyle(
                    fontSize: 19,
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
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 30, color: Color(0x40ffffff)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fact('Unit kerja', unit),
            const SizedBox(width: 10),
            _fact('Jabatan', role),
          ],
        ),
      ],
    ),
  );
}

class _AttributeIcon extends StatelessWidget {
  const _AttributeIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 32,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: mist,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: blue, size: 16),
    ),
  );
}
