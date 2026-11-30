import 'package:flutter/material.dart';

import '../shared/branding.dart';

const _border = Color(0xffdce9f6);
const _muted = Color(0xff4c6380);

enum ProfileAttribute {
  name('Nama lengkap', Icons.person_outline),
  email('Email profil', Icons.mail_outline, TextInputType.emailAddress),
  phone('Nomor telepon', Icons.phone_outlined, TextInputType.phone),
  unit('Unit kerja', Icons.apartment_rounded),
  role('Jabatan', Icons.badge_outlined);

  const ProfileAttribute(
    this.label,
    this.icon, [
    this.keyboard = TextInputType.text,
  ]);

  final String label;
  final IconData icon;
  final TextInputType keyboard;

  String? validate(String? input) {
    final value = input?.trim() ?? '';
    return switch (this) {
      name when value.isEmpty => 'Masukkan nama lengkap.',
      email when !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value) =>
        'Masukkan alamat email yang valid.',
      phone
          when value.isNotEmpty &&
              !RegExp(r'^\+?[\d ()-]*\d[\d ()-]*$').hasMatch(value) =>
        'Masukkan nomor telepon yang valid.',
      _ => null,
    };
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.attributes,
    required this.onUpdate,
    required this.onSignOut,
  });

  final Map<ProfileAttribute, String> attributes;
  final void Function(ProfileAttribute, String) onUpdate;
  final VoidCallback onSignOut;

  Future<void> _edit(BuildContext context, ProfileAttribute attribute) async {
    final formKey = GlobalKey<FormState>();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String savedValue = '';
        void save() {
          final form = formKey.currentState!;
          if (!form.validate()) return;
          form.save();
          Navigator.pop(dialogContext, savedValue);
        }

        return AlertDialog(
          title: Text('Edit ${attribute.label.toLowerCase()}'),
          scrollable: true,
          content: Form(
            key: formKey,
            child: TextFormField(
              autofocus: true,
              initialValue: attributes[attribute],
              keyboardType: attribute.keyboard,
              textCapitalization: attribute.keyboard == TextInputType.text
                  ? TextCapitalization.words
                  : TextCapitalization.none,
              textInputAction: TextInputAction.done,
              maxLength: attribute == ProfileAttribute.email ? 254 : 80,
              decoration: InputDecoration(
                labelText: attribute.label,
                counterText: '',
              ),
              validator: attribute.validate,
              onSaved: (value) => savedValue = value?.trim() ?? '',
              onFieldSubmitted: (_) => save(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(onPressed: save, child: const Text('Simpan')),
          ],
        );
      },
    );
    if (context.mounted && value != null) onUpdate(attribute, value);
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
                onTap: () => _edit(context, field),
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
                trailing: const Icon(
                  Icons.chevron_right_rounded,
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Identity(name: attributes[ProfileAttribute.name]!),
      const SizedBox(height: 20),
      _section(context, 'Informasi pribadi', [
        ProfileAttribute.name,
        ProfileAttribute.email,
        ProfileAttribute.phone,
      ]),
      const SizedBox(height: 16),
      _section(context, 'Pekerjaan', [
        ProfileAttribute.unit,
        ProfileAttribute.role,
      ]),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: onSignOut,
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text('Keluar'),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          backgroundColor: const Color.fromARGB(255, 196, 40, 40),
          foregroundColor: const Color.fromARGB(255, 255, 255, 255),
          side: const BorderSide(color: _border),
          textStyle: Theme.of(context).textTheme.labelMedium,
        ),
      ),
    ],
  );
}

class _Identity extends StatelessWidget {
  const _Identity({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 32),
      const CircleAvatar(
        radius: 45,
        backgroundColor: Color.fromARGB(255, 255, 255, 255),
        foregroundColor: blue,
        child: Icon(Icons.person_outline_rounded, size: 32),
      ),
      const SizedBox(height: 10),
      Text(
        name,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: navy,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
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
