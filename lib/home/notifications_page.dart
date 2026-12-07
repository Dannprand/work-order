import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../shared/branding.dart';
import '../shared/notification_model.dart';
import '../shared/ui.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    super.key,
    required this.notifications,
    required this.onRead,
    this.onOpen,
  });

  final ValueListenable<List<HelpdeskNotification>> notifications;
  final ValueChanged<int?> onRead;
  final ValueChanged<int>? onOpen;

  // Sama dengan header halaman lain: tombol bulat putih dan judul 19.
  Widget _appBar(BuildContext context) => SliverAppBar(
    key: const ValueKey('notifications-sliver-app-bar'),
    primary: false,
    pinned: true,
    floating: true,
    automaticallyImplyLeading: false,
    toolbarHeight: 82,
    titleSpacing: pageInset,
    // Warna padat agar daftar tidak tembus saat digulir di bawahnya.
    backgroundColor: WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.scrolledUnder)
          ? const Color(0xffd6e9fc)
          : Colors.transparent,
    ),
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    title: Row(
      children: [
        const BackCircleButton(),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            child: const Text('Notifikasi', style: AppText.pageTitle),
          ),
        ),
      ],
    ),
  );

  Widget _summary(int unread) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(pageInset, 6, pageInset, 12),
    sliver: SliverToBoxAdapter(
      child: Text(
        unread > 0 ? '$unread belum dibaca' : 'Semua sudah dibaca',
        style: AppText.section,
      ),
    ),
  );

  Widget _list(List<HelpdeskNotification> items) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(pageInset, 0, pageInset, 16),
    sliver: SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return _NotificationCard(
          key: ValueKey(item.id),
          item: item,
          onTap: () {
            if (!item.read) onRead(item.id);
            onOpen?.call(item.ticketId);
          },
        );
      },
    ),
  );

  Widget _markAllBar(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(pageInset, 8, pageInset, 12),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => onRead(null),
        icon: const Icon(Icons.done_all_rounded, size: 18),
        label: const Text('Tandai semua dibaca'),
        style: primaryButton(),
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
            constraints: const BoxConstraints(maxWidth: pageMaxWidth),
            child: ValueListenableBuilder(
              valueListenable: notifications,
              builder: (context, items, child) {
                final unread = items.where((item) => !item.read).length;
                return Column(
                  children: [
                    Expanded(
                      child: CustomScrollView(
                        slivers: [
                          _appBar(context),
                          if (items.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: _EmptyNotifications(),
                            )
                          else ...[
                            _summary(unread),
                            _list(items),
                          ],
                        ],
                      ),
                    ),
                    if (unread > 0) _markAllBar(context),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) => const Center(
    child: EmptyState(
      icon: Icons.notifications_none_rounded,
      title: 'Belum ada notifikasi.',
      message: 'Pembaruan tiket Anda akan muncul di sini.',
    ),
  );
}

// Model belum punya jenis notifikasi, jadi jenis ditentukan dari judulnya.
// Ikon dan warnanya mengikuti status tiket agar maknanya sama di semua halaman.
TicketStatus _kindOf(String title) {
  final lower = title.toLowerCase();
  if (lower.contains('selesai')) return TicketStatus.done;
  if (lower.contains('diproses')) return TicketStatus.active;
  return TicketStatus.open;
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({super.key, required this.item, this.onTap});

  final HelpdeskNotification item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Perubahan belum dibaca ke dibaca memudar, bukan berkedip.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final unread = !item.read;
    final kind = _kindOf(item.title);
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      label: unread ? 'Belum dibaca' : null,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: radius,
          // Belum dibaca: garis biru. Sudah dibaca: garis tipis biasa.
          border: Border.all(
            color: unread ? const Color(0xff9cc2f0) : ticketLine,
            width: unread ? 1.4 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: duration,
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: kind.tint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(kind.icon, size: 20, color: kind.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: AppText.cardTitle.copyWith(
                                  fontSize: 14,
                                  fontWeight: unread
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            // Ruangnya tetap ada agar judul tidak bergeser.
                            AnimatedOpacity(
                              opacity: unread ? 1 : 0,
                              duration: duration,
                              child: const ExcludeSemantics(
                                child: Tag(
                                  'Baru',
                                  color: Colors.white,
                                  tint: blue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(item.description, style: AppText.meta),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
