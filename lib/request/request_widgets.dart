import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Warna pembeda perspektif: tugas untuk saya vs tiket saya.
Color perspectiveColor(bool isAssignedTask) =>
    isAssignedTask ? navy : accentBlue;

class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.name,
    required this.color,
    this.radius = 19,
  });

  final String name;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color.withValues(alpha: 0.12),
        child: Text(
          initials,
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
      ExcludeSemantics(child: Icon(status.icon, size: 14, color: status.color)),
      Flexible(
        child: Text(
          status.label,
          style: AppText.chip.copyWith(color: status.color),
        ),
      ),
    ],
  );
}

/// Label orang dan departemen pada kartu, sama di Beranda dan daftar.
///
/// Tugas untuk saya: pengirim dan departemen asalnya.
/// Tiket saya: petugas dan departemen tujuannya.
({String person, String department}) ticketParties(
  HelpdeskTicket ticket, {
  required bool assignedView,
}) => assignedView
    ? (
        person: 'Pengirim: ${ticket.requestedBy}',
        department: 'Departemen asal: ${ticket.department}',
      )
    : (
        person: 'Petugas: ${ticket.assignee}',
        department: 'Departemen tujuan: ${ticket.department}',
      );

/// Kartu tiket dan tugas yang dipakai di Beranda dan halaman daftar.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.assignedView,
    this.useCategoryTitle = false,
    this.onTap,
  });

  final HelpdeskTicket ticket;
  final bool assignedView;

  /// Ringkasan Beranda menonjolkan kategori komplain, bukan judul.
  final bool useCategoryTitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final parties = ticketParties(ticket, assignedView: assignedView);
    return RecordCard(
      // Tiket memakai kunci lama `request-card-{id}`; work order diberi
      // awalan karena id-nya bisa sama dengan id tiket.
      cardKey: ValueKey(
        ticket.isFacility
            ? 'request-card-facility-${ticket.id}'
            : 'request-card-${ticket.id}',
      ),
      title: useCategoryTitle ? ticketCategory(ticket) : ticket.title,
      subtitle: ticket.number,
      subtitleStyle: AppText.code,
      status: StatusTag(ticket.status),
      details: [
        Text(
          parties.person,
          style: AppText.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: perspectiveColor(assignedView),
          ),
        ),
        Text(parties.department, style: AppText.meta),
      ],
      footer: formatTicketDate(ticket.createdAt),
      onTap: onTap,
    );
  }
}

/// Bilah sebaran status yang tumbuh dari kiri saat tampil, seperti bilah
/// valuasi pada Binance. Hanya hiasan data: jumlahnya selalu ditulis juga
/// di legenda atau hitungan di dekatnya.
class StatusSpread extends StatelessWidget {
  const StatusSpread({super.key, required this.counts, this.height = 8});

  final Map<TicketStatus, int> counts;
  final double height;

  @override
  Widget build(BuildContext context) {
    final present = [
      for (final status in TicketStatus.values)
        if ((counts[status] ?? 0) > 0) status,
    ];
    if (present.isEmpty) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, progress, child) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: progress,
            child: child,
          ),
        ),
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 3,
            children: [
              for (final status in present)
                Expanded(
                  flex: counts[status]!,
                  child: ColoredBox(color: status.color),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
