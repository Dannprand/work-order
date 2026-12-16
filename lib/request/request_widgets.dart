import 'dart:math' as math;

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
        .where((part) => part.isNotEmpty && part != '&')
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

/// Bentuk karcis: sudut lembut, dua coakan di sisi, dan garis putus yang
/// memisahkan potongan bawah setinggi [stub].
class TicketShape extends ShapeBorder {
  const TicketShape({required this.stub});

  final double stub;

  static const _notch = 7.0;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final y = rect.bottom - stub;
    return Path.combine(
      PathOperation.difference,
      Path()..addRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.card)),
      ),
      Path()
        ..addOval(Rect.fromCircle(center: Offset(rect.left, y), radius: _notch))
        ..addOval(
          Rect.fromCircle(center: Offset(rect.right, y), radius: _notch),
        ),
    );
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final line = Paint()
      ..color = ruleStrong
      ..strokeWidth = 1;
    final y = rect.bottom - stub;
    for (var x = rect.left + 14; x < rect.right - 14; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), line);
    }
  }

  @override
  ShapeBorder scale(double t) => TicketShape(stub: stub * t);
}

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
    final stub = math.max(38.0, MediaQuery.textScalerOf(context).scale(38));
    return Material(
      // Tiket memakai kunci lama `request-card-{id}`; work order diberi
      // awalan karena id-nya bisa sama dengan id tiket.
      key: ValueKey(
        ticket.isFacility
            ? 'request-card-facility-${ticket.id}'
            : 'request-card-${ticket.id}',
      ),
      color: pageSurface,
      shape: TicketShape(stub: stub),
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
                    color: perspectiveColor(assignedView),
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
                        Text(
                          parties.person,
                          style: AppText.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: perspectiveColor(assignedView),
                          ),
                        ),
                        Text(parties.department, style: AppText.meta),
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
