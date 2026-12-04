import 'package:flutter/foundation.dart';

import '../profile/profile_attribute.dart';
import '../loan/loan_model.dart';
import '../request/request_model.dart';
import 'notification_model.dart';

class HelpdeskController extends ChangeNotifier {
  HelpdeskController({required String email})
    : profile = {
        ProfileAttribute.name: 'Staf Helpdesk',
        ProfileAttribute.email: email,
      },
      notifications = ValueNotifier([
        (
          id: 3,
          title: 'Tiket sedang diproses',
          ticketId: 3,
          description: ticketDescription(sampleRequests[0]),
          read: false,
        ),
        (
          id: 1,
          title: 'Tiket selesai',
          ticketId: 1,
          description: ticketDescription(sampleRequests[2]),
          read: false,
        ),
      ]);

  final Map<ProfileAttribute, String> profile;
  final List<HelpdeskTicket> requests = [...sampleRequests];
  final List<HelpdeskTicket> assignedTickets = [...sampleAssignments];
  final ValueNotifier<List<HelpdeskNotification>> notifications;

  Map<TicketStatus, int> _countsFor(List<HelpdeskTicket> tickets) {
    final counts = {for (final status in TicketStatus.values) status: 0};
    for (final ticket in tickets) {
      counts.update(ticket.status, (count) => count + 1);
    }
    return counts;
  }

  Map<TicketStatus, int> get requestCounts => _countsFor(requests);

  Map<TicketStatus, int> get assignedCounts => _countsFor(assignedTickets);

  void updateProfile(ProfileAttribute attribute, String value) {
    profile[attribute] = value;
    notifyListeners();
  }

  HelpdeskTicket addRequest(TicketRequest request) {
    final ticket = HelpdeskTicket(
      id:
          requests.map((ticket) => ticket.id).reduce((a, b) => a > b ? a : b) +
          1,
      title: request.title,
      description: request.description,
      status: TicketStatus.open,
      department: request.department,
      assignee: unassigned,
      category: request.category,
      location: request.location,
      urgency: request.urgency,
      details: request.details,
      requestedBy: profile[ProfileAttribute.name]!,
      createdAt: DateTime.now(),
      attachments: request.attachments,
    );
    requests.insert(0, ticket);
    notifications.value = [
      (
        id: ticket.id,
        title: 'Tiket berhasil dibuat',
        ticketId: ticket.id,
        description: ticketDescription(ticket),
        read: false,
      ),
      ...notifications.value,
    ];
    notifyListeners();
    return ticket;
  }

  final List<Loan> loans = [...sampleLoans];

  List<Loan> get myLoans =>
      loans.where((loan) => loan.borrower == _accountName).toList();

  static const _accountName = 'Staf Helpdesk';

  HelpdeskTicket? findTicket(int id) {
    for (final ticket in [...requests, ...assignedTickets]) {
      if (ticket.id == id) return ticket;
    }
    return null;
  }

  /// Mengubah tiket dan mencatat kejadiannya di riwayat.
  void updateTicket(
    int id, {
    required String event,
    TicketStatus? status,
    String? assignee,
    String? note,
  }) {
    for (final list in [requests, assignedTickets]) {
      final index = list.indexWhere((ticket) => ticket.id == id);
      if (index < 0) continue;
      final ticket = list[index];
      list[index] = ticket.copyWith(
        status: status,
        assignee: assignee,
        events: [
          ...ticket.events,
          (
            title: event,
            actor: profile[ProfileAttribute.name]!,
            at: DateTime.now(),
            note: note,
          ),
        ],
      );
    }
    notifyListeners();
  }

  void addLoan(LoanDraft draft) {
    loans.insert(
      0,
      Loan(
        id: loans.fold(0, (top, loan) => loan.id > top ? loan.id : top) + 1,
        item: draft.item,
        quantity: draft.quantity,
        from: draft.from,
        until: draft.until,
        purpose: draft.purpose,
        location: draft.location,
        borrower: _accountName,
        status: LoanStatus.waiting,
      ),
    );
    notifyListeners();
  }

  void setLoanStatus(int id, LoanStatus status, {String? note}) {
    final index = loans.indexWhere((loan) => loan.id == id);
    if (index < 0) return;
    loans[index] = loans[index].copyWith(status: status, note: note);
    notifyListeners();
  }

  void markNotificationsRead(int? id) {
    notifications.value = [
      for (final item in notifications.value)
        if (id == null || item.id == id)
          (
            id: item.id,
            title: item.title,
            ticketId: item.ticketId,
            description: item.description,
            read: true,
          )
        else
          item,
    ];
  }

  @override
  void dispose() {
    notifications.dispose();
    super.dispose();
  }
}
