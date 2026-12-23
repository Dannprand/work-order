import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../loan/loan_pages.dart';
import '../request/request_chat_page.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/notification_model.dart';
import '../shared/processing_loading.dart';
import '../shared/ui.dart';

/// Membuka isi notifikasi: percakapan untuk pesan, detail peminjaman untuk
/// peminjaman, dan detail tiket untuk yang lain. Dipakai kartu di halaman Notifikasi dan notifikasi HP.
Future<void> openNotification(
  BuildContext context,
  HelpdeskController controller, {
  required NotificationKind kind,
  required String ticketKey,
}) async {
  // Notifikasi HP hanya menampilkan kabar terakhir per tiket dan jenis, jadi
  // yang lebih lama ikut dianggap dibaca.
  for (final item in controller.notifications.value) {
    if (!item.read && item.kind == kind && item.ticketKey == ticketKey) {
      controller.markNotificationsRead(item.id);
    }
  }
  final loan = controller.loans
      .where((loan) => 'ticket-${loan.ticketId}' == ticketKey)
      .firstOrNull;
  // Tiket dari notifikasi bisa tidak ada di kedua daftar, misalnya tiket
  // peminjaman atau work order yang sudah selesai.
  HelpdeskTicket? ticket = controller.findTicket(ticketKey);
  // Persetujuan dan serah terima ada di detail peminjaman, bukan di tiketnya.
  if (loan != null &&
      (kind == NotificationKind.loan ||
          (kind == NotificationKind.ticket && ticket == null))) {
    pushPage(context, LoanDetailPage(controller: controller, id: loan.id));
    return;
  }
  if (ticket == null) {
    await ProcessingActions.run(context, () async {
      try {
        ticket = await controller.fetchTicket(ticketKey);
      } on ApiException catch (e) {
        if (context.mounted) showMessage(context, e.message);
      }
    });
  }
  final found = ticket;
  if (found == null || !context.mounted) return;
  final assigned = controller.assignedTickets.any(
    (task) => task.key == ticketKey,
  );
  // Tiket peminjaman tidak masuk "Tugas saya", tetapi lawan bicara petugas
  // tetap peminjamnya.
  final lending = loan != null && loan.borrowerId != controller.userId;
  pushPage(
    context,
    kind == NotificationKind.message
        ? RequestChatPage(
            controller: controller,
            ticket: found,
            isAssignedTask: assigned || lending,
          )
        : RequestDetailPage(
            controller: controller,
            ticket: found,
            isAssignedTask: assigned,
          ),
  );
}
