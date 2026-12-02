import 'package:flutter/material.dart';

import '../home/notifications_page.dart';
import '../request/request_model.dart';
import 'branding.dart';
import 'helpdesk_controller.dart';
import 'processing_loading.dart';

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
          onRead: (id) => ProcessingActions.run(context, () {
            controller.markNotificationsRead(id);
          }),
        ),
      ),
    );
  }

  Widget _navigationBar(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 0, pageInset, 8),
    child: Material(
      color: Colors.white,
      elevation: 4,
      shadowColor: const Color(0x223d6b9e),
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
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
              icon: Icon(Icons.home_outlined, size: 20),
              selectedIcon: Icon(Icons.home_rounded, color: blue, size: 20),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.outbox_outlined, size: 20),
              selectedIcon: Icon(Icons.outbox_rounded, color: blue, size: 20),
              label: 'Tiket',
            ),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined, size: 20),
              selectedIcon: Icon(
                Icons.assignment_turned_in_rounded,
                color: blue,
                size: 20,
              ),
              label: 'Tugas',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded, size: 20),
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
                              style: TextStyle(color: muted, fontSize: 10),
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
                            ),
                            icon: Badge.count(
                              count: unread,
                              isLabelVisible: unread > 0,
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                size: 22,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
                if (onCreateTicket != null)
                  Padding(
                    padding: const EdgeInsets.only(right: pageInset, bottom: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: onCreateTicket,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: ink,
                          side: const BorderSide(color: Color(0xffdeebf8)),
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          textStyle: Theme.of(context).textTheme.labelMedium,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Buat tiket'),
                      ),
                    ),
                  ),
                _navigationBar(context),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
