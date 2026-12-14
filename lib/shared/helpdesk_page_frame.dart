import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../home/notifications_page.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import 'branding.dart';
import 'helpdesk_controller.dart';
import 'processing_loading.dart';
import 'ui.dart' show compactButton, showMessage;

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
          onOpen: (ticketKey) async {
            // Tiket dari notifikasi bisa tidak ada di kedua daftar, misalnya
            // tiket peminjaman atau work order yang sudah selesai.
            HelpdeskTicket? ticket = controller.findTicket(ticketKey);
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
            Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => RequestDetailPage(
                  controller: controller,
                  ticket: found,
                  isAssignedTask: controller.assignedTickets.any(
                    (task) => task.key == ticketKey,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Header biru menekuk, sama dengan Login dan halaman turunan.
  Widget _header(BuildContext context) => CurvedHeader(
    padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset - 6, 12),
    child: Row(
      children: [
        const AppLogo(size: 34, color: Colors.white),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ciputra Hospital Helpdesk',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: softBlue, fontSize: 10),
              ),
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppText.pageTitle.copyWith(color: Colors.white),
                ),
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
                color: Colors.white,
                style: IconButton.styleFrom(minimumSize: const Size.square(48)),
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
                              // Cincin sewarna header agar titik terpisah dari ikon.
                              border: Border.all(color: blue, width: 1.5),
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
    // Garis tipis, bukan bayangan: Dusk memisahkan permukaan dengan
    // hairline dan tingkat kertas.
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: ticketLine)),
    ),
    child: SafeArea(
      top: false,
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => AppText.chip.copyWith(
              color: states.contains(WidgetState.selected) ? blue : muted,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w600
                  : FontWeight.w500,
            ),
          ),
        ),
        child: NavigationBar(
          height: 56,
          labelPadding: EdgeInsets.zero,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          // Tanpa indikator: tab aktif cukup ditandai ikon terisi dan
          // label biru, seperti bilah navigasi pada referensi.
          indicatorColor: Colors.transparent,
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
      child: Column(
        children: [
          _header(context),
          Expanded(
            child: HeaderSheet(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: pageMaxWidth),
                    child: Column(
                      children: [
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
                                    // Bayangan memisahkan tombol yang melayang
                                    // dari daftar yang digulir di bawahnya.
                                    style: compactButton().copyWith(
                                      minimumSize: const WidgetStatePropertyAll(
                                        Size(0, 48),
                                      ),
                                      padding: const WidgetStatePropertyAll(
                                        EdgeInsets.symmetric(horizontal: 18),
                                      ),
                                      elevation: const WidgetStatePropertyAll(
                                        2,
                                      ),
                                      shadowColor: WidgetStatePropertyAll(
                                        ink.withValues(alpha: 0.25),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 20,
                                    ),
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
            ),
          ),
          // Sama dengan HeaderSheet: jarak bilah status tidak boleh masuk
          // ke SafeArea bawaan NavigationBar.
          MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: _navigationBar(context),
          ),
        ],
      ),
    ),
  );
}
