import 'package:flutter/material.dart';

import '../home/notifications_page.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import 'branding.dart';
import 'helpdesk_controller.dart';

export 'design_system.dart';

/// Kerangka tab utama: header bermerek, isi, dan navigasi bawah.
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

  Widget _header(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 18, pageInset - 6, 14),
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 10),
              ),
              Semantics(
                header: true,
                child: Text(title, style: AppText.pageTitle),
              ),
            ],
          ),
        ),
        ValueListenableBuilder(
          valueListenable: controller.notifications,
          builder: (context, items, child) {
            final unread = items.where((item) => !item.read).length;
            return Semantics(
              value: unread > 0 ? '$unread belum dibaca' : null,
              child: IconButton(
              tooltip: 'Notifikasi',
              onPressed: () => _openNotifications(context),
              color: ink,
              style: IconButton.styleFrom(
                minimumSize: const Size.square(48),
              ),
              icon: SizedBox.square(
                dimension: 26,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Center(
                      child: Icon(Icons.notifications_none_rounded, size: 25),
                    ),
                    if (unread > 0)
                      Positioned(
                        key: const ValueKey('notification-unread-indicator'),
                        top: 1,
                        right: 1,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: unreadDot,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              ),
            );
          },
        ),
      ],
    ),
  );

  Widget _navigationBar(BuildContext context) => DecoratedBox(
    // Satu-satunya permukaan terangkat: memisahkan navigasi dari isi.
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Color(0x14103469),
          blurRadius: 12,
          offset: Offset(0, -2),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: states.contains(WidgetState.selected) ? blue : muted,
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w600,
            ),
          ),
        ),
        child: NavigationBar(
          height: 64,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: softBlue,
          indicatorShape: const CircleBorder(),
          selectedIndex: selectedTab,
          onDestinationSelected: onNavigate,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined, color: muted, size: 22),
              selectedIcon: Icon(Icons.home_rounded, color: blue, size: 22),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.outbox_outlined, color: muted, size: 22),
              selectedIcon: Icon(Icons.outbox_rounded, color: blue, size: 22),
              label: 'Tiket',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined, color: muted, size: 22),
              selectedIcon: Icon(
                Icons.assignment_turned_in_rounded,
                color: blue,
                size: 22,
              ),
              label: 'Tugas',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, color: muted, size: 22),
              selectedIcon: Icon(Icons.person_rounded, color: blue, size: 22),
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
                  constraints: const BoxConstraints(maxWidth: pageMaxWidth),
                  child: Column(
                    children: [
                      _header(context),
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            body,
                            if (onCreateTicket != null)
                              Positioned(
                                right: pageInset,
                                bottom: 10,
                                child: FilledButton.icon(
                                  onPressed: onCreateTicket,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: accentBlue,
                                    foregroundColor: Colors.white,
                                    side: BorderSide.none,
                                    elevation: 2,
                                    shadowColor: const Color(0x40103469),
                                    minimumSize: const Size(0, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.field,
                                      ),
                                    ),
                                    textStyle: AppText.action,
                                  ),
                                  icon: const Icon(Icons.add_rounded, size: 20),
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
