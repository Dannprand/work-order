import 'package:flutter/foundation.dart';

import '../profile/profile_attribute.dart';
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
          description: ticketDescription(sampleRequests[0]),
          read: false,
        ),
        (
          id: 1,
          title: 'Tiket selesai',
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
    final ticket = (
      id:
          requests.map((ticket) => ticket.id).reduce((a, b) => a > b ? a : b) +
          1,
      title: request.title,
      description: request.description,
      status: TicketStatus.open,
      department: request.department,
      assignee: request.assignee,
      requestedBy: profile[ProfileAttribute.name]!,
      createdAt: DateTime.now(),
      attachments: request.attachments,
    );
    requests.insert(0, ticket);
    notifications.value = [
      (
        id: ticket.id,
        title: 'Tiket berhasil dibuat',
        description: ticketDescription(ticket),
        read: false,
      ),
      ...notifications.value,
    ];
    notifyListeners();
    return ticket;
  }

  void markNotificationsRead(int? id) {
    notifications.value = [
      for (final item in notifications.value)
        if (id == null || item.id == id)
          (
            id: item.id,
            title: item.title,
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
