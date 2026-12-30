import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shared/ui.dart';
import 'request_model.dart';

/// Warna pembeda perspektif: tugas untuk saya vs tiket saya.
Color perspectiveColor(bool isAssignedTask) =>
    isAssignedTask ? navy : accentBlue;

/// Warna avatar departemen pada "Tiket saya".
/// Building & Facility memakai hijau, sedangkan ICT tetap memakai biru.
Color departmentAvatarColor(String department) {
  return departmentInitials(department) == 'BF' ? success : accentBlue;
}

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

/// Baris "Petugas: …" dengan nama petugas ditebalkan.
Widget _handlerLine(String assignee, TextStyle style) => Text.rich(
  TextSpan(
    text: 'Petugas: ',
    children: [
      TextSpan(
        text: assignee,
        style: assignee == unassigned
            ? null
            : const TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  ),
  style: style,
);

/// Kartu tiket dan tugas yang dipakai di Beranda dan halaman daftar.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.ticket,
    required this.assignedView,
    this.useCategoryTitle = false,
    this.showHandler = false,
    this.onTap,
  });

  final HelpdeskTicket ticket;
  final bool assignedView;

  /// Ringkasan Beranda menonjolkan kategori komplain, bukan judul.
  final bool useCategoryTitle;

  /// Di daftar tugas: sebut juga petugasnya, di bawah pengirim.
  final bool showHandler;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final parties = ticketParties(ticket, assignedView: assignedView);
    final avatarInitials = assignedView
        ? null
        : departmentInitials(ticket.department);
    final stub = math.max(38.0, MediaQuery.textScalerOf(context).scale(38));
    return Material(
      // Tiket memakai kunci lama `request-card-{id}`; work order diberi
      // awalan karena id-nya bisa sama dengan id tiket.
      key: ValueKey(
        ticket.isFacility
            ? 'request-card-facility-${ticket.id}'
            : 'request-card-${ticket.id}',
      ),
      color: fieldFill,
      shape: SlipShape(stub: stub),
      elevation: cardElevation,
      shadowColor: cardShadow,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PersonAvatar(
                    name: assignedView ? ticket.requestedBy : ticket.department,
                    initials: avatarInitials,
                    color: assignedView
                        ? accentBlue
                        : departmentAvatarColor(ticket.department),
                    radius: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          useCategoryTitle
                              ? ticketCategory(ticket)
                              : ticket.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.cardTitle.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 10,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(ticket.number, style: AppText.code),
                            DecoratedBox(
                              decoration: ShapeDecoration(
                                color: ticket.status.tint,
                                shape: const StadiumBorder(),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                child: StatusTag(ticket.status),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (assignedView)
                          Text(
                            parties.person,
                            style: AppText.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: accentBlue,
                            ),
                          )
                        else
                          // Nama ditebalkan, jadi labelnya lebih ringan.
                          _handlerLine(
                            ticket.assignee,
                            AppText.bodySmall.copyWith(
                              fontWeight: FontWeight.w500,
                              color: accentBlue,
                            ),
                          ),
                        Text(parties.department, style: AppText.meta),
                        if (assignedView && showHandler)
                          _handlerLine(ticket.assignee, AppText.meta),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: stub,
              color: ticket.status.tint.withValues(alpha: 0.45),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.centerLeft,
              child: Text(
                formatTicketDate(ticket.createdAt),
                style: AppText.caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
