import '../loan/loan_model.dart';
import '../request/request_model.dart';

/// Kalimat notifikasi, dipakai di HP dan di daftar notifikasi aplikasi.
///
/// Judul: apa yang terjadi dan siapa pelakunya. Isi: masalah atau barangnya
/// dulu (Android memotong isi menjadi satu baris), lalu asalnya. Nomor tiket
/// tidak ditampilkan karena tidak menjelaskan apa pun bagi penerima.
typedef NotificationText = ({String title, String body});

/// [mine]: penerima adalah pengirim tiketnya. [isNew]: baru dibuat.
/// [newlyAssigned]: penerima baru saja menjadi petugasnya.
NotificationText ticketNotificationText(
  HelpdeskTicket ticket, {
  required bool mine,
  bool isNew = false,
  bool newlyAssigned = false,
}) {
  final noun = ticket.isFacility ? 'Laporan' : 'Tiket';
  final from = _known(ticket.requestedBy) ? ' dari ${ticket.requestedBy}' : '';
  final place = ticket.isFacility ? ticket.location : ticket.department;
  final handler = ticket.assignee == unassigned
      ? ''
      : 'oleh ${ticket.assignee}';
  final origin = _join([ticket.title, place]);
  final handled = _join([ticket.title, handler]);

  if (mine) {
    return switch (ticket.status) {
      _ when isNew => (title: '$noun Anda sudah masuk', body: ticket.title),
      TicketStatus.done => (title: '$noun Anda sudah selesai', body: handled),
      TicketStatus.active => (
        title: '$noun Anda sedang ditangani',
        body: handled,
      ),
      TicketStatus.open => (
        title: '$noun Anda menunggu petugas',
        body: ticket.title,
      ),
      _ => (title: '$noun Anda diperbarui', body: handled),
    };
  }
  if (newlyAssigned) {
    return (
      title: 'Anda mendapat tugas baru',
      body: _join([
        ticket.title,
        [ticket.requestedBy, place].where(_known).join(', '),
      ]),
    );
  }
  if (isNew) {
    final urgent = ticket.urgency == Urgency.urgent;
    final what = ticket.isFacility ? 'laporan kerusakan' : 'tiket baru';
    return (
      title: urgent
          ? 'Mendesak: $what$from'
          : '${what[0].toUpperCase()}${what.substring(1)}$from',
      body: origin,
    );
  }
  return switch (ticket.status) {
    TicketStatus.done => (title: '$noun$from selesai', body: handled),
    TicketStatus.active => (
      title: '$noun$from sedang ditangani',
      body: handled,
    ),
    TicketStatus.open => (title: '$noun$from menunggu petugas', body: origin),
    _ => (title: '$noun$from diperbarui', body: origin),
  };
}

/// [mine]: penerima adalah peminjamnya, bukan petugas ICT.
NotificationText loanNotificationText(Loan loan, {required bool mine}) {
  final who = _known(loan.borrower) ? loan.borrower : 'Peminjam';
  if (mine) {
    return switch (loan.status) {
      LoanStatus.waiting => (
        title: 'Pengajuan pinjam sudah masuk',
        body: loan.title,
      ),
      LoanStatus.approved => (
        title: 'Barang siap diambil',
        body: _join([loan.title, 'ambil di ICT']),
      ),
      LoanStatus.borrowed => (
        title: 'Barang sudah Anda terima',
        body: loan.title,
      ),
      LoanStatus.returned => (title: 'Pengembalian selesai', body: loan.title),
      LoanStatus.rejected => (title: 'Peminjaman ditolak', body: loan.title),
      LoanStatus.cancelled => (
        title: 'Peminjaman dibatalkan',
        body: loan.title,
      ),
    };
  }
  return (
    title: switch (loan.status) {
      LoanStatus.waiting => '$who ingin meminjam barang',
      LoanStatus.approved => 'Peminjaman $who disetujui',
      LoanStatus.borrowed => 'Barang sudah diserahkan ke $who',
      LoanStatus.returned => '$who sudah mengembalikan barang',
      LoanStatus.rejected => 'Peminjaman $who ditolak',
      LoanStatus.cancelled => '$who membatalkan peminjaman',
    },
    body: _join([loan.title, loan.borrowerUnit]),
  );
}

/// [message] null bila isinya gagal dimuat; [about] judul tiket atau barang.
NotificationText chatNotificationText(ChatMessage? message, {String? about}) {
  final sender = message?.sender ?? '';
  final text = message?.message.trim() ?? '';
  return (
    title: _known(sender) ? sender : 'Pesan baru',
    body: text.isNotEmpty
        ? text
        : _join([
            if (message != null && message.attachments.isNotEmpty)
              'Mengirim lampiran',
            about ?? '',
          ], orElse: 'Ketuk untuk membuka percakapan'),
  );
}

bool _known(String? text) => text != null && text.isNotEmpty && text != '-';

String _join(List<String?> parts, {String orElse = ''}) {
  final known = parts.where(_known).join(' · ');
  return known.isEmpty ? orElse : known;
}
