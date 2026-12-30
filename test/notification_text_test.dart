import 'package:flutter_test/flutter_test.dart';
import 'package:helpdesk/loan/loan_model.dart';
import 'package:helpdesk/request/request_model.dart';
import 'package:helpdesk/shared/notification_text.dart';

HelpdeskTicket _ticket({
  TicketStatus status = TicketStatus.open,
  Urgency urgency = Urgency.normal,
  String assignee = unassigned,
  TicketSource source = TicketSource.ticket,
}) => HelpdeskTicket(
  id: 3,
  source: source,
  title: 'Printer macet',
  description: '',
  status: status,
  urgency: urgency,
  department: 'Farmasi',
  location: 'Ruang 302',
  assignee: assignee,
  requestedBy: 'Rina',
  createdAt: DateTime(2026),
  attachments: const [],
);

Loan _loan(LoanStatus status) => Loan(
  id: 1,
  status: status,
  borrowerId: 5,
  borrower: 'Rina',
  borrowerUnit: 'Farmasi',
  items: const [],
  purpose: '',
  createdAt: DateTime(2026),
);

ChatMessage _message(String text, {List<String> files = const []}) =>
    ChatMessage(
      id: 1,
      sender: 'Budi',
      message: text,
      at: DateTime(2026),
      attachments: files,
    );

void main() {
  test('Tiket: petugas melihat pengirim, masalah, dan asalnya', () {
    expect(ticketNotificationText(_ticket(), mine: false, isNew: true), (
      title: 'Tiket baru dari Rina',
      body: 'Printer macet · Farmasi',
    ));
    expect(
      ticketNotificationText(
        _ticket(urgency: Urgency.urgent),
        mine: false,
        isNew: true,
      ).title,
      'Mendesak: tiket baru dari Rina',
    );
    expect(
      ticketNotificationText(
        _ticket(source: TicketSource.facility),
        mine: false,
        isNew: true,
      ),
      (title: 'Laporan kerusakan dari Rina', body: 'Printer macet · Ruang 302'),
    );
    expect(
      ticketNotificationText(
        _ticket(status: TicketStatus.active, assignee: 'Budi'),
        mine: false,
        newlyAssigned: true,
      ),
      (
        title: 'Anda mendapat tugas baru',
        body: 'Printer macet · Rina, Farmasi',
      ),
    );
  });

  test('Tiket: pengirim melihat perkembangan dan petugasnya', () {
    expect(
      ticketNotificationText(
        _ticket(status: TicketStatus.active, assignee: 'Budi'),
        mine: true,
      ),
      (title: 'Tiket Anda sedang ditangani', body: 'Printer macet · oleh Budi'),
    );
  });

  test('Peminjaman: peminjam dan petugas mendapat kalimat berbeda', () {
    expect(
      loanNotificationText(_loan(LoanStatus.approved), mine: true).title,
      'Barang siap diambil',
    );
    expect(loanNotificationText(_loan(LoanStatus.waiting), mine: false), (
      title: 'Rina ingin meminjam barang',
      body: 'Peminjaman · Farmasi',
    ));
  });

  test('Chat: nama pengirim dan isi pesan', () {
    expect(chatNotificationText(_message('Sudah dicek.')), (
      title: 'Budi',
      body: 'Sudah dicek.',
    ));
    expect(
      chatNotificationText(_message('', files: ['a.jpg']), about: 'Printer'),
      (title: 'Budi', body: 'Mengirim lampiran · Printer'),
    );
    expect(chatNotificationText(null).title, 'Pesan baru');
  });
}
