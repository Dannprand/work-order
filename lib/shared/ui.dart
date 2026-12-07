import 'package:flutter/material.dart';

import 'design_system.dart';

export 'design_system.dart';

/// Jarak isi halaman: sejajar tepi, dengan ruang bawah untuk menggulir.
const pagePadding = EdgeInsets.fromLTRB(pageInset, 4, pageInset, 24);

void pushPage(BuildContext context, Widget page) =>
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

// ---------------------------------------------------------------------------
// Judul bagian
// ---------------------------------------------------------------------------

/// Judul bagian sederhana di antara kartu.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.top = 20});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 10),
    child: Semantics(
      header: true,
      child: Text(text, style: AppText.section),
    ),
  );
}

/// Judul bagian dengan keterangan dan aksi opsional di kanan.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: AppText.section),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppText.meta),
              ],
            ],
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(width: 8),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: blue,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              textStyle: AppText.action,
            ),
            child: Text(actionLabel!),
          ),
        ],
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Permukaan dan baris
// ---------------------------------------------------------------------------

const cardShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
  side: BorderSide(color: ticketLine),
);

const cardSurface = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
  border: Border.fromBorderSide(BorderSide(color: ticketLine)),
);

const cardDivider = Divider(height: 28, thickness: 1, color: ticketLine);

/// Satu panel putih berisi baris-baris yang dipisah garis tipis.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: cardShape,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0)
            const Divider(
              height: 1,
              thickness: 1,
              indent: 16,
              endIndent: 16,
              color: ticketLine,
            ),
          child,
        ],
      ],
    ),
  );
}

/// Ikon di lingkaran biru muda: penanda jenis item, bukan hiasan.
class LeadingIcon extends StatelessWidget {
  const LeadingIcon(
    this.icon, {
    super.key,
    this.size = 40,
    this.color = accentBlue,
    this.tint = softBlue,
  });

  final IconData icon;
  final double size;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
      child: Icon(icon, color: color, size: size * 0.5),
    ),
  );
}

/// Baris panel: judul, keterangan, dan panah bila dapat diketuk.
class PanelRow extends StatelessWidget {
  const PanelRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    minTileHeight: 56,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    leading: icon == null ? null : LeadingIcon(icon!, size: 36),
    title: Text(
      title,
      style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w700),
    ),
    subtitle: subtitle == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(subtitle!, style: AppText.meta),
          ),
    trailing:
        trailing ??
        (onTap == null
            ? null
            : const Icon(Icons.chevron_right_rounded, color: muted, size: 22)),
  );
}

/// Chip berwarna lembut. Selalu berisi teks agar tidak bergantung warna saja.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, required this.color, required this.tint});

  final String text;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tint,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Text(text, style: AppText.chip.copyWith(color: color)),
    ),
  );
}

/// Kartu daftar yang dapat diketuk: tiket, tugas, peminjaman, barang.
///
/// Urutan isi: judul, nomor atau keterangan singkat, chip status di kanan,
/// lalu rincian, dan terakhir catatan waktu.
class RecordCard extends StatelessWidget {
  const RecordCard({
    super.key,
    this.cardKey,
    required this.title,
    this.subtitle,
    this.leading,
    this.status,
    this.details = const [],
    this.footer,
    this.onTap,
  });

  final Key? cardKey;
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? status;
  final List<Widget> details;
  final String? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    key: cardKey,
    color: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.compact)),
      side: BorderSide(color: ticketLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: AppText.cardTitle),
                            if (subtitle != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: AppText.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (status != null) ...[
                        const SizedBox(width: 10),
                        status!,
                      ],
                    ],
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    for (final detail in details)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: detail,
                      ),
                  ],
                  if (footer != null) ...[
                    const SizedBox(height: 8),
                    Text(footer!, style: AppText.caption),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Kartu putih berisi beberapa informasi yang berkaitan.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: cardSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Pasangan label dan nilai: label redup di kiri, nilai tebal di kanan.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: AppText.meta.copyWith(fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: AppText.bodySmall.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Keterangan singkat di dalam kartu tipis, misalnya bagian yang kosong.
class InlineNotice extends StatelessWidget {
  const InlineNotice(this.message, {super.key, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(AppRadius.compact),
      border: Border.all(color: ticketLine),
    ),
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: muted),
          const SizedBox(width: 10),
        ],
        Expanded(child: Text(message, style: AppText.meta)),
      ],
    ),
  );
}

/// Aksi di bawah halaman, tetap terlihat saat isi digulir.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: children,
    ),
  );
}

// ---------------------------------------------------------------------------
// Formulir
// ---------------------------------------------------------------------------

/// Kelompok isian: nomor langkah, judul, satu baris bantuan, lalu isian.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    this.step,
    required this.title,
    this.helper,
    required this.children,
  });

  final int? step;
  final String title;
  final String? helper;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: cardSurface,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (step != null) ...[
              ExcludeSemantics(
                child: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: softBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$step',
                    style: AppText.chip.copyWith(color: accentBlue),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: AppText.section),
                  ),
                  if (helper != null) ...[
                    const SizedBox(height: 2),
                    Text(helper!, style: AppText.meta),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    ),
  );
}

OutlineInputBorder _fieldBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide(color: color, width: width),
    );

/// Gaya isian standar: sudut 14, isi hampir putih, garis tipis, fokus biru.
InputDecoration fieldStyle(String label, {String? hint, Widget? suffixIcon}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      suffixIcon: suffixIcon,
      alignLabelWithHint: true,
      counterText: '',
      errorMaxLines: 2,
      labelStyle: const TextStyle(fontSize: 13, color: muted),
      floatingLabelStyle: const TextStyle(
        fontSize: 13,
        color: accentBlue,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(fontSize: 13, color: muted),
      errorStyle: const TextStyle(fontSize: 12, color: danger),
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: _fieldBorder(ticketLine),
      enabledBorder: _fieldBorder(ticketLine),
      focusedBorder: _fieldBorder(accentBlue, 1.5),
      errorBorder: _fieldBorder(danger),
      focusedErrorBorder: _fieldBorder(danger, 1.5),
    );

/// Gaya kolom cari: ikon kaca pembesar dan petunjuk singkat.
InputDecoration searchFieldStyle(
  String hint, {
  Widget? suffixIcon,
  Color focusColor = accentBlue,
}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(fontSize: 13, color: muted),
  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: muted),
  prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 46),
  suffixIcon: suffixIcon,
  filled: true,
  fillColor: Colors.white,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(vertical: 13),
  border: _fieldBorder(ticketLine),
  enabledBorder: _fieldBorder(ticketLine),
  focusedBorder: _fieldBorder(focusColor, 1.5),
);

/// Pilihan tarik-turun yang serupa dengan isian teks.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.items,
    required this.itemLabel,
    this.initialValue,
    this.onChanged,
    this.onSaved,
    this.validator,
  });

  final String label;
  final List<T> items;
  final String Function(T) itemLabel;
  final T? initialValue;
  final ValueChanged<T?>? onChanged;
  final FormFieldSetter<T>? onSaved;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: initialValue,
    isExpanded: true,
    decoration: fieldStyle(label),
    style: AppText.field,
    dropdownColor: Colors.white,
    borderRadius: BorderRadius.circular(AppRadius.field),
    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: muted),
    items: [
      for (final item in items)
        DropdownMenuItem(value: item, child: Text(itemLabel(item))),
    ],
    onChanged: onChanged ?? (_) {},
    onSaved: onSaved,
    validator: validator,
  );
}

// ---------------------------------------------------------------------------
// Tombol
// ---------------------------------------------------------------------------

final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppRadius.field),
);

/// Aksi utama selebar wadah.
ButtonStyle primaryButton([Color color = accentBlue]) => FilledButton.styleFrom(
  backgroundColor: color,
  foregroundColor: Colors.white,
  disabledBackgroundColor: const Color(0xffd5dfeb),
  disabledForegroundColor: muted,
  minimumSize: const Size.fromHeight(48),
  shape: _buttonShape,
  textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
);

/// Aksi pendamping bergaris.
ButtonStyle secondaryButton([Color color = accentBlue]) =>
    OutlinedButton.styleFrom(
      foregroundColor: color,
      backgroundColor: Colors.white,
      side: BorderSide(color: color.withValues(alpha: 0.45)),
      minimumSize: const Size.fromHeight(48),
      shape: _buttonShape,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );

/// Tombol selebar teksnya, untuk bilah aksi.
ButtonStyle compactButton([Color color = accentBlue]) => FilledButton.styleFrom(
  backgroundColor: color,
  foregroundColor: Colors.white,
  minimumSize: const Size(0, 46),
  padding: const EdgeInsets.symmetric(horizontal: 14),
  shape: _buttonShape,
  textStyle: AppText.action,
);

ButtonStyle compactOutlinedButton([Color color = accentBlue]) =>
    OutlinedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: color,
      side: BorderSide(color: color.withValues(alpha: 0.45)),
      minimumSize: const Size(0, 46),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      shape: _buttonShape,
      textStyle: AppText.action,
    );

// ---------------------------------------------------------------------------
// Lembar bawah
// ---------------------------------------------------------------------------

/// Bingkai lembar bawah: sama untuk semua isian.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    this.subtitle,
    this.surfaceKey,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final Key? surfaceKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Container(
      key: surfaceKey,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
            maxWidth: pageMaxWidth,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 12, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xffc9d9ec),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(title, style: AppText.intro),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 4),
                              Text(subtitle!, style: AppText.meta),
                            ],
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                      color: muted,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<T?> showSheet<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => sheet,
    );

// ---------------------------------------------------------------------------
// Keadaan kosong dan pesan
// ---------------------------------------------------------------------------

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: pageInset, vertical: 28),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LeadingIcon(icon, size: 56),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppText.cardTitle.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(message, textAlign: TextAlign.center, style: AppText.meta),
        if (actionLabel != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: accentBlue,
              minimumSize: const Size(0, 44),
              textStyle: AppText.action,
            ),
            child: Text(actionLabel!),
          ),
        ],
      ],
    ),
  );
}

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(message)));

/// Lembar bawah untuk meminta satu isian teks; null bila dibatalkan.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String action,
  Color actionColor = accentBlue,
}) => showSheet<String>(
  context,
  _TextSheet(
    title: title,
    label: label,
    action: action,
    actionColor: actionColor,
  ),
);

class _TextSheet extends StatefulWidget {
  const _TextSheet({
    required this.title,
    required this.label,
    required this.action,
    required this.actionColor,
  });

  final String title;
  final String label;
  final String action;
  final Color actionColor;

  @override
  State<_TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<_TextSheet> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Bagian ini wajib diisi.');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: widget.title,
    children: [
      TextField(
        controller: _controller,
        autofocus: true,
        minLines: 2,
        maxLines: 4,
        style: AppText.field,
        textCapitalization: TextCapitalization.sentences,
        decoration: fieldStyle(widget.label).copyWith(errorText: _error),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _save,
        style: primaryButton(widget.actionColor),
        child: Text(widget.action),
      ),
    ],
  );
}
