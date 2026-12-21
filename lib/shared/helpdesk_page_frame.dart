import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../home/notifications_page.dart';
import '../request/request_detail_page.dart';
import '../request/request_model.dart';
import 'branding.dart';
import 'helpdesk_controller.dart';
import 'processing_loading.dart';
import 'ui.dart' show cardShape, glassCircle, showMessage, softShadows;

export 'design_system.dart';

/// Tinggi kapsul navigasi bawah beserta jaraknya ke tepi layar. Isi halaman
/// memanjang sampai di belakang kapsul, jadi daftar dan tombol mengambang
/// perlu jarak bawah sebesar ini agar tidak tertutup.
double floatingNavSpace(BuildContext context) =>
    6 + 64 + math.max(10, MediaQuery.viewPaddingOf(context).bottom);

/// Kerangka tab utama: kepala berjudul besar, isi, dan navigasi bawah.
class HelpdeskPageFrame extends StatelessWidget {
  const HelpdeskPageFrame({
    super.key,
    required this.title,
    required this.selectedTab,
    required this.controller,
    required this.onNavigate,
    required this.body,
    this.titleAction,
    this.overlay,
  });

  final String title;
  final int selectedTab;
  final HelpdeskController controller;
  final void Function(int, {TicketStatus? filter}) onNavigate;
  final Widget body;

  /// Tombol kecil di samping judul besar.
  final Widget? titleAction;

  /// Lapisan di atas isi, misalnya menu tombol plus.
  final Widget? overlay;

  /// Kepala ala Wise: logo aplikasi (ke Profil), lonceng, lalu judul besar.
  Widget _header(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: statusBarStyle,
    child: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: pageMaxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Buka profil',
                      child: InkWell(
                        onTap: () => onNavigate(3),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: mist,
                            shape: BoxShape.circle,
                            border: Border.all(color: glassRim),
                            boxShadow: softShadows,
                          ),
                          child: Image.asset(
                            'assets/images/helpdesk_logo_icon.png',
                            color: logoTint,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    NotificationButton(controller: controller),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Flexible(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.figure.copyWith(
                            fontSize: 28,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                    if (titleAction case final action?) ...[
                      const SizedBox(width: 10),
                      action,
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  /// Nomor tab sesuai urutan di bilah. Pinjam bernomor 4 (ditambahkan
  /// belakangan) agar Profil tetap 3.
  static const _tabs = [0, 1, 2, 4, 3];

  /// Kapsul kaca yang mengambang di atas latar.
  Widget _navigationBar(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: pageMaxWidth),
          child: DecoratedBox(
            // Pekat, supaya isi yang lewat di belakangnya tidak tembus.
            decoration: ShapeDecoration(
              color: pageSurface,
              shape: cardShape,
              shadows: softShadows,
            ),
            child: ClipRSuperellipse(
              borderRadius: BorderRadius.circular(AppRadius.card),
              // Jarak bawah perangkat sudah ditangani SafeArea di luar.
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                removeTop: true,
                child: NavigationBarTheme(
                  data: NavigationBarThemeData(
                    labelTextStyle: WidgetStateProperty.resolveWith(
                      // Hanya ikon yang menandai tab aktif; label tetap sama.
                      (states) => AppText.chip.copyWith(
                        color: muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  child: NavigationBar(
                    height: 64,
                    labelPadding: EdgeInsets.zero,
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    // Tab aktif: ikon biru tebal tanpa pil.
                    indicatorColor: Colors.transparent,
                    selectedIndex: _tabs.indexOf(selectedTab),
                    onDestinationSelected: (index) => onNavigate(_tabs[index]),
                    destinations: [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined, color: muted, size: 22),
                        selectedIcon: Icon(
                          Icons.home_rounded,
                          color: blue,
                          size: 22,
                        ),
                        label: 'Beranda',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.outbox_outlined,
                          color: muted,
                          size: 22,
                        ),
                        selectedIcon: Icon(
                          Icons.outbox_rounded,
                          color: blue,
                          size: 22,
                        ),
                        label: 'Tiket',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.assignment_outlined,
                          color: muted,
                          size: 22,
                        ),
                        selectedIcon: Icon(
                          Icons.assignment_turned_in_rounded,
                          color: blue,
                          size: 22,
                        ),
                        label: 'Tugas',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.inventory_2_outlined,
                          color: muted,
                          size: 22,
                        ),
                        selectedIcon: Icon(
                          Icons.inventory_2_rounded,
                          color: blue,
                          size: 22,
                        ),
                        label: 'Pinjam',
                      ),
                      NavigationDestination(
                        icon: Icon(
                          Icons.person_outline_rounded,
                          color: muted,
                          size: 22,
                        ),
                        selectedIcon: Icon(
                          Icons.person_rounded,
                          color: blue,
                          size: 22,
                        ),
                        label: 'Profil',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: helpdeskBackground,
      // Kapsul navigasi melayang di atas isi; tidak ada latar di belakangnya.
      child: Stack(
        children: [
          Column(
            children: [
              _header(context),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: pageMaxWidth),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [body, ?overlay],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            // Jarak bilah status tidak boleh masuk ke SafeArea bawaan
            // NavigationBar.
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: _navigationBar(context),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Lonceng notifikasi bulat dengan titik belum dibaca.
class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key, required this.controller});

  final HelpdeskController controller;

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

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller.notifications,
    builder: (context, items, child) {
      final unread = items.where((item) => !item.read).length;
      return Semantics(
        value: unread > 0 ? '$unread belum dibaca' : null,
        child: IconButton(
          tooltip: 'Notifikasi',
          onPressed: () => _openNotifications(context),
          color: ink,
          style: glassCircle(),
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
                        // Cincin sewarna tombol agar titik terpisah dari ikon.
                        border: Border.all(color: pageSurface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
