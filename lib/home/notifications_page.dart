import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/notification_model.dart';
import '../shared/ui.dart' show Tag;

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
        IconButton.filled(
          tooltip: 'Kembali',
          onPressed: () => Navigator.maybePop(context),
          style: IconButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: blue,
          ),
          icon: const Icon(Icons.chevron_left_rounded, size: 24),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Notifikasi',
            style: TextStyle(
              color: ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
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
        style: const TextStyle(
          color: ink,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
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
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 50),
          backgroundColor: blue,
          foregroundColor: Colors.white,
          textStyle: Theme.of(context).textTheme.labelLarge,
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
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(pageInset),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.notifications_none_rounded, size: 40, color: blue),
        SizedBox(height: 12),
        Text(
          'Belum ada notifikasi.',
          style: TextStyle(
            color: ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 4),
        Text(
          'Pembaruan tiket Anda akan muncul di sini.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 12),
        ),
      ],
    ),
  );
}

// Model belum punya jenis notifikasi, jadi ikon ditentukan dari judulnya.
(IconData, Color) _kindOf(String title) {
  if (title.contains('selesai')) {
    return (Icons.check_rounded, const Color(0xff1f7a5c));
  }
  if (title.contains('diproses')) {
    return (Icons.autorenew_rounded, const Color(0xff9a5b00));
  }
  return (Icons.confirmation_number_outlined, blue);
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
    final (icon, color) = _kindOf(item.title);
    final radius = BorderRadius.circular(18);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        // Belum dibaca: putih terangkat. Sudah dibaca: rata dan pudar.
        color: unread ? Colors.white : const Color(0x99ffffff),
        borderRadius: radius,
        border: Border.all(
          color: unread ? const Color(0xff9cc2f0) : Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: unread ? const Color(0x2b103469) : const Color(0x00103469),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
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
                    color: unread ? color : color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: unread ? Colors.white : color,
                  ),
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
                              style: TextStyle(
                                color: ink,
                                fontSize: 14,
                                height: 1.3,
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
                            child: ExcludeSemantics(
                              excluding: !unread,
                              child: const Tag(
                                'Baru',
                                color: Colors.white,
                                tint: blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.description,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.45,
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
    );
  }
}
