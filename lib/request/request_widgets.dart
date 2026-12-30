import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Warna pembeda perspektif: tugas untuk saya vs tiket saya.
Color perspectiveColor(bool isAssignedTask) =>
    isAssignedTask ? navy : accentBlue;

/// Inisial departemen untuk avatar: unit ICT disingkat "IT" (hanya di ikon;
/// teksnya tetap nama dari server), singkatan satu kata lain tampil utuh, nama
/// berkata banyak diambil huruf depannya ("Building & Facility" → "BF").
String departmentInitials(String name) {
  final trimmed = name.trim();
  if (trimmed == 'ICT') return 'IT';
  final isAcronym = RegExp(r'^[A-Z]{2,4}$').hasMatch(trimmed);
  return isAcronym ? trimmed : _initials(trimmed);
}

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty && part != '&')
    .take(2)
    .map((part) => part.characters.first.toUpperCase())
    .join();

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    required this.color,
    this.radius = 19,
    this.background,
    this.initials,
  });

  final String name;

  /// Kosong berarti huruf depan dua kata pertama [name].
  final String? initials;
  final Color color;
  final double radius;

  /// Kosong berarti basuhan tipis dari [color].
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: background ?? color.withValues(alpha: 0.12),
        // Belum ada orangnya: inisial "BD" terbaca seperti nama.
        child: initials == null && name == unassigned
            ? Icon(Icons.person_outline_rounded, color: color, size: radius)
            : Text(
                initials ?? _initials(name),
                style: TextStyle(
                  color: color,
                  fontSize: radius * 0.66,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}

/// Rentang hari singkat untuk filter: "1–16 Des 2026", "28 Nov – 3 Des 2026",
/// atau satu tanggal bila awal dan akhirnya sama.
String formatDayRange(DateTimeRange range) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final DateTimeRange(:start, :end) = range;
  String day(DateTime d) => '${d.day} ${months[d.month - 1]}';
  if (DateUtils.isSameDay(start, end)) return '${day(end)} ${end.year}';
  if (start.year != end.year) {
    return '${day(start)} ${start.year} – ${day(end)} ${end.year}';
  }
  if (start.month == end.month) {
    return '${start.day}–${day(end)} ${end.year}';
  }
  return '${day(start)} – ${day(end)} ${end.year}';
}

String formatTicketDate(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  final localDate = date.toLocal();
  final day = localDate.day.toString().padLeft(2, '0');
  final month = months[localDate.month - 1];
  final hour = localDate.hour.toString().padLeft(2, '0');
  final minute = localDate.minute.toString().padLeft(2, '0');
  return '$day $month ${localDate.year}, $hour:$minute';
}

/// Status tiket sebagai teks plus satu ikon, tanpa chip berisi warna: Dusk
/// memakai warna penuh hanya untuk sinyal, dan label tetap terbaca tanpa warna.
class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});

  final TicketStatus status;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      ExcludeSemantics(
        child: Icon(status.icon, size: 14, color: vivid(status.color)),
      ),
      Flexible(
        child: Text(
          status.label,
          style: AppText.chip.copyWith(color: status.color),
        ),
      ),
    ],
  );
}

/// Kartu tiket dan tugas yang dipakai di Beranda dan halaman daftar.
///
/// Dibaca dari atas: nomor dan status, masalahnya dan kapan, lalu siapa.
/// Tugas untuk saya: pengirim (dengan departemen asalnya) dan petugas.
/// Tiket saya: petugas dan departemen tujuan.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.assignedView,
    this.onTap,
  });

  final HelpdeskTicket ticket;
  final bool assignedView;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final handler = _CardFact(
      label: 'Petugas',
      value: ticket.assignee,
      pending: ticket.assignee == unassigned,
    );
    final facts = assignedView
        ? [
            _CardFact(
              label: 'Pengirim',
              value: ticket.requestedBy,
              note: ticket.department,
              noteLabel: 'Departemen asal: ${ticket.department}',
            ),
            handler,
          ]
        : [
            handler,
            _CardFact(label: 'Departemen tujuan', value: ticket.department),
          ];
    // Huruf HP yang besar tidak muat dua kolom.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
    return Material(
      // Tiket memakai kunci lama `request-card-{id}`; work order diberi
      // awalan karena id-nya bisa sama dengan id tiket.
      key: ValueKey(
        ticket.isFacility
            ? 'request-card-facility-${ticket.id}'
            : 'request-card-${ticket.id}',
      ),
      color: fieldFill,
      shape: cardShape,
      elevation: cardElevation,
      shadowColor: cardShadow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status yang panjang turun baris, tidak terpotong.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    ticket.number,
                    style: AppText.code.copyWith(color: muted),
                  ),
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: ticket.status.tint,
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: StatusTag(ticket.status),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                ticket.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.cardTitle.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 3),
              Text(formatTicketDate(ticket.createdAt), style: AppText.meta),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 12, 4, 12),
                child: Divider(height: 1, thickness: 1, color: ticketLine),
              ),
              if (stacked)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: facts,
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [for (final fact in facts) Expanded(child: fact)],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Satu keterangan di kaki kartu tiket: label kecil di atas nilainya.
class _CardFact extends StatelessWidget {
  const _CardFact({
    required this.label,
    required this.value,
    this.note,
    this.noteLabel,
    this.pending = false,
  });

  final String label;
  final String value;

  /// Baris kecil di bawah nilai; [noteLabel] dibacakan pembaca layar.
  final String? note;
  final String? noteLabel;

  /// Belum ada nilainya (petugas belum ditunjuk): tidak ditebalkan.
  final bool pending;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption),
      const SizedBox(height: 1),
      Text(
        value,
        style: AppText.bodySmall.copyWith(
          color: pending ? muted : accentBlue,
          fontWeight: pending ? FontWeight.w400 : FontWeight.w600,
        ),
      ),
      if (note case final note?)
        Text(note, semanticsLabel: noteLabel, style: AppText.meta),
    ],
  );
}
