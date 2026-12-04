import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/helpdesk_page_frame.dart';
import '../shared/notification_model.dart';

const _line = Color(0xffdeebf8);
const _unreadTint = Color(0xffe8f2ff);
const _panelRadius = Radius.circular(18);

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    super.key,
    required this.notifications,
    required this.onRead,
  });

  final ValueListenable<List<HelpdeskNotification>> notifications;
  final ValueChanged<int?> onRead;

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
    sliver: DecoratedSliver(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(_panelRadius),
      ),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, thickness: 1, color: _line),
        itemBuilder: (context, index) {
          final item = items[index];
          return _NotificationRow(
            key: ValueKey(item.id),
            item: item,
            borderRadius: BorderRadius.vertical(
              top: index == 0 ? _panelRadius : Radius.zero,
              bottom: index == items.length - 1 ? _panelRadius : Radius.zero,
            ),
            onTap: item.read ? null : () => onRead(item.id),
          );
        },
      ),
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

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    super.key,
    required this.item,
    required this.borderRadius,
    this.onTap,
  });

  final HelpdeskNotification item;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Perubahan belum dibaca ke dibaca memudar, bukan berkedip.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: item.read ? Colors.white : _unreadTint,
        borderRadius: borderRadius,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ruang titik tetap ada agar teks tidak bergeser.
                SizedBox(
                  width: 18,
                  height: 18,
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: item.read ? 0 : 1,
                      duration: duration,
                      child: Icon(
                        Icons.circle,
                        color: blue,
                        size: 8,
                        semanticLabel: item.read ? null : 'Belum dibaca',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          color: item.read ? muted : ink,
                          fontSize: 14,
                          height: 1.3,
                          fontWeight: item.read
                              ? FontWeight.w600
                              : FontWeight.w800,
                        ),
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
