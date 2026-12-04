import 'package:flutter/material.dart';

import '../home/notifications_page.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import 'branding.dart';
import 'helpdesk_controller.dart';

const pageInset = 22.0;
const ink = Color(0xff152c4a);
const muted = Color(0xff4c6380);

class HelpdeskPageFrame extends StatelessWidget {
  const HelpdeskPageFrame({
    super.key,
    required this.title,
    required this.selectedTab,
    required this.controller,
    required this.onNavigate,
    required this.body,
    this.onCreateTicket,
  });

  final String title;
  final int selectedTab;
  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final Widget body;
  final VoidCallback? onCreateTicket;

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NotificationsPage(
          notifications: controller.notifications,
          // Aksi lokal: langsung diterapkan tanpa overlay loading.
          onRead: (id) async => controller.markNotificationsRead(id),
          onOpen: (ticketId) {
            final ticket = controller.findTicket(ticketId);
            if (ticket == null) return;
            Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => RequestDetailPage(
                  controller: controller,
                  ticket: ticket,
                  isAssignedTask: controller.assignedTickets.any(
                    (task) => task.id == ticketId,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _navigationBar(BuildContext context) => Container(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => Theme.of(context).textTheme.labelSmall?.copyWith(
              color: states.contains(WidgetState.selected) ? blue : muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        child: NavigationBar(
          height: 62,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xffdceeff),
          indicatorShape: const CircleBorder(),
          selectedIndex: selectedTab,
          onDestinationSelected: onNavigate,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: muted, size: 20),
              selectedIcon: Icon(Icons.home_rounded, color: blue, size: 20),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.outbox_outlined, color: muted, size: 20),
              selectedIcon: Icon(Icons.outbox_rounded, color: blue, size: 20),
              label: 'Tiket',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined, color: muted, size: 20),
              selectedIcon: Icon(
                Icons.assignment_turned_in_rounded,
                color: blue,
                size: 20,
              ),
              label: 'Tugas',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, color: muted, size: 20),
              selectedIcon: Icon(Icons.person_rounded, color: blue, size: 20),
              label: 'Profil',
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: helpdeskBackground,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          pageInset,
                          20,
                          pageInset,
                          14,
                        ),
                        child: Row(
                          children: [
                            const AppLogo(size: 34),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Ciputra Hospital Helpdesk',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 10,
                                    ),
                                  ),
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      color: ink,
                                      fontSize: 19,
                                      height: 1.16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ValueListenableBuilder(
                              valueListenable: controller.notifications,
                              builder: (context, items, child) {
                                final unread = items
                                    .where((item) => !item.read)
                                    .length;
                                return IconButton.filled(
                                  tooltip: 'Notifikasi',
                                  onPressed: () => _openNotifications(context),
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: blue,
                                    fixedSize: const Size.square(42),
                                  ),
                                  icon: SizedBox.square(
                                    dimension: 24,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        const Center(
                                          child: Icon(
                                            Icons.notifications_none_rounded,
                                            size: 22,
                                          ),
                                        ),
                                        if (unread > 0)
                                          Positioned(
                                            key: const ValueKey(
                                              'notification-unread-indicator',
                                            ),
                                            top: 0,
                                            right: 0,
                                            child: Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: const Color(0xffe5484d),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 1.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            body,
                            if (onCreateTicket != null)
                              Positioned(
                                right: pageInset,
                                bottom: 6,
                                child: FilledButton.icon(
                                  onPressed: onCreateTicket,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xff2f70b6),
                                    foregroundColor: Colors.white,
                                    side: BorderSide.none,
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    textStyle: Theme.of(context)
                                        .textTheme
                                        .labelMedium,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 17),
                                  label: const Text('Buat tiket'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _navigationBar(context),
          ],
        ),
      ),
    ),
  );
}
