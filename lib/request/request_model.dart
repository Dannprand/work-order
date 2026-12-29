import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../facility/facility_job_model.dart';

import '../shared/design_system.dart';

/// Gambar tiket: dari server (dimuat dengan token) atau foto yang baru
/// dipilih di form dan belum diunggah.
class TicketAttachment {
  TicketAttachment.file(XFile this.file)
    : name = file.name,
      _load = file.readAsBytes;

  TicketAttachment.remote({required this.name, required this._load})
    : file = null;

  final String name;
  final XFile? file;
  final Future<Uint8List> Function() _load;
  Future<Uint8List>? _bytes;

  /// Diunduh sekali lalu disimpan, agar tidak diunduh ulang setiap rebuild.
  Future<Uint8List> bytes() => _bytes ??= _load();
}

/// Asal data di server; tiket dan work order punya nomor id sendiri-sendiri.
enum TicketSource { ticket, facility }

enum TicketStatus {
  open('Terbuka', Icons.inbox_outlined),
  active('Diproses', Icons.schedule_rounded),
  done('Selesai', Icons.check_rounded),
  waitingApproval('Menunggu persetujuan', Icons.how_to_reg_outlined),
  onHold('Ditunda', Icons.pause_circle_outline_rounded),
  waitingConfirm('Menunggu', Icons.fact_check_outlined),
  rejected('Ditolak', Icons.block_rounded),
  cancelled('Dibatalkan', Icons.close_rounded);

  const TicketStatus(this.label, this.icon);

  final String label;
  final IconData icon;

  Color get color => switch (this) {
    open => apricotInk,
    active => blue,
    done => success,
    waitingApproval => violet,
    onHold => taupe,
    waitingConfirm => teal,
    rejected => danger,
    cancelled => neutral,
  };

  Color get tint => switch (this) {
    open => apricotTint,
    active => softBlue,
    done => successTint,
    waitingApproval => violetTint,
    onHold => taupeTint,
    waitingConfirm => tealTint,
    rejected => dangerTint,
    cancelled => neutralTint,
  };
}

/// Prioritas dari server. Tiket: low, normal, high, urgent.
/// Work order Building & Facility: normal, urgent, development.
enum Urgency {
  low('Rendah'),
  normal('Sedang'),
  high('Tinggi'),
  urgent('Mendesak'),
  development('Pengembangan');

  const Urgency(this.label);

  final String label;
}

/// Staf dari `metadata.staff` atau petugas sebuah tiket. [unitIds] kosong
/// berarti unit kerjanya tidak diketahui.
typedef StaffMember = ({int id, String name, List<int> unitIds});

/// Satu entri riwayat. [photos] berisi foto progres work order.
typedef TicketEvent = ({
  String title,
  String actor,
  DateTime at,
  String? note,
  List<TicketAttachment> photos,
});

class HelpdeskTicket {
  const HelpdeskTicket({
    required this.id,
    required this.source,
    required this.title,
    required this.description,
    required this.status,
    required this.department,
    required this.assignee,
    required this.requestedBy,
    required this.createdAt,
    required this.attachments,
    this.serverNumber,
    this.assigneeIds = const [],
    this.assignedStaff = const [],
    this.unitId,
    this.requesterId,
    this.category,
    this.location = '',
    this.urgency = Urgency.normal,
    this.details = const {},
    this.events = const [],
    this.isLoan = false,
    this.facility,
  });

  final int id;
  final TicketSource source;
  final String? serverNumber;
  final String title;
  final String description;
  final TicketStatus status;

  /// Departemen yang relevan bagi perspektif daftar: unit tujuan di
  /// "Tiket saya", departemen asal pengirim di "Tugas saya".
  final String department;
  final String assignee;
  final List<int> assigneeIds;

  /// Petugas beserta namanya, untuk memilih tempat yang dialihkan.
  final List<StaffMember> assignedStaff;

  /// Unit tujuan tiket, untuk menyaring rekan penerima pengalihan.
  final int? unitId;

  /// Akun pengirim; ia tidak boleh menjadi petugas tiketnya sendiri.
  final int? requesterId;
  final String requestedBy;
  final DateTime createdAt;
  final List<TicketAttachment> attachments;
  final String? category;
  final String location;
  final Urgency urgency;
  final Map<String, String> details;
  final List<TicketEvent> events;
  final bool isLoan;

  /// Hanya untuk work order Building & Facility.
  final FacilityJobInfo? facility;

  /// Kunci unik lintas sumber, karena tiket dan work order bisa berbagi id.
  String get key => '${source.name}-$id';

  bool get isFacility => source == TicketSource.facility;

  /// Nomor work order yang tampil di seluruh aplikasi. Server yang
  /// menentukan; bila tidak dikirim, dibentuk dari id (WO-0003).
  String get number => serverNumber ?? 'WO-${id.toString().padLeft(4, '0')}';

  /// Riwayat selalu diawali pembuatan tiket.
  List<TicketEvent> get history => [
    (
      title: isFacility ? 'Laporan dibuat' : 'Tiket dibuat',
      actor: requestedBy,
      at: createdAt,
      note: null,
      photos: const [],
    ),
    ...events,
  ];

  bool get isRunning => !const [
    TicketStatus.done,
    TicketStatus.rejected,
    TicketStatus.cancelled,
  ].contains(status);
}

/// Isian form buat tiket, siap dikirim ke server.
typedef TicketRequest = ({
  String title,
  String description,
  String location,
  String floor,

  /// Jawaban isian tambahan kategori, per id isian.
  Map<String, String> fields,

  /// Isian tambahan dengan labelnya, untuk halaman tinjau.
  Map<String, String> details,
  List<TicketAttachment> attachments,
});

const unassigned = 'Belum ditunjuk';

String ticketDescription(HelpdeskTicket ticket) =>
    '${ticket.number}: ${ticket.title}';

String ticketCategory(HelpdeskTicket ticket) => ticket.category ?? 'Lainnya';

/// Satu pesan chat tiket dari server.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.message,
    required this.at,
    this.attachments = const [],
    this.isMine = false,
    this.isNew = false,
  });

  final int id;
  final String sender;
  final String message;
  final DateTime at;

  /// Nama berkas yang dilampirkan pada pesan.
  final List<String> attachments;
  final bool isMine;
  final bool isNew;

  String get time {
    final local = at.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
