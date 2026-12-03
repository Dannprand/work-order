import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../shared/branding.dart';
import '../shared/notification_model.dart';

const _border = Color(0xffd6e6f7);
const _muted = Color(0xff4c6380);

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    super.key,
    required this.notifications,
    required this.onRead,
  });

  final ValueListenable<List<HelpdeskNotification>> notifications;
  final ValueChanged<int?> onRead;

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
                          SliverAppBar(
                            key: const ValueKey('notifications-sliver-app-bar'),
                            primary: false,
                            pinned: true,
                            floating: true,
                            snap: true,
                            expandedHeight: 112,
                            toolbarHeight: 64,
                            backgroundColor: Colors.transparent,
                            surfaceTintColor: Colors.transparent,
                            elevation: 0,
                            leadingWidth: 56,
                            leading: IconButton.filled(
                              tooltip: 'Kembali',
                              onPressed: () => Navigator.maybePop(context),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: navy,
                              ),
                              icon: const Icon(
                                Icons.chevron_left_rounded,
                                size: 24,
                              ),
                            ),
                            flexibleSpace: FlexibleSpaceBar(
                              titlePadding: const EdgeInsetsDirectional.only(
                                start: 72,
                                bottom: 16,
                              ),
                              title: const Text(
                                'Notifikasi',
                                style: TextStyle(
                                  color: navy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              background: const Padding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  72,
                                  0,
                                  18,
                                  58,
                                ),
                                child: Align(
                                  alignment: Alignment.bottomLeft,
                                  child: Text(
                                    'Pembaruan aktivitas Anda',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (unread > 0)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(22, 8, 18, 0),
                              sliver: SliverToBoxAdapter(
                                child: Text(
                                  '$unread belum dibaca',
                                  style: const TextStyle(
                                    color: _muted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          if (items.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Text('Belum ada notifikasi.'),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                8,
                                18,
                                12,
                              ),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final item = items[index];
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: _NotificationTile(
                                        item: item,
                                        onTap: item.read
                                            ? null
                                            : () => onRead(item.id),
                                      ),
                                    );
                                  },
                                  childCount: items.length,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (unread > 0)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: () => onRead(null),
                            icon: const Icon(Icons.done_all_rounded, size: 17),
                            label: const Text('Tandai semua dibaca'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              backgroundColor: Colors.white,
                              foregroundColor: blue,
                              side: const BorderSide(color: _border),
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .labelMedium,
                            ),
                          ),
                        ),
                      ),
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, this.onTap});

  final HelpdeskNotification item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: item.read ? Colors.white : const Color(0xfff4f9ff),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: item.read ? _border : const Color(0xffbad8fa)),
    ),
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      leading: SizedBox.square(
        dimension: 38,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: item.read ? mist : const Color(0xffdbeeff),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            item.read
                ? Icons.notifications_none_rounded
                : Icons.notifications_active_outlined,
            size: 18,
            color: item.read ? _muted : blue,
          ),
        ),
      ),
      title: Text(
        item.title,
        style: TextStyle(
          color: navy,
          fontSize: 13,
          fontWeight: item.read ? FontWeight.w600 : FontWeight.w800,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          item.description,
          style: const TextStyle(fontSize: 11, height: 1.35, color: _muted),
        ),
      ),
      trailing: item.read
          ? null
          : const Icon(
              Icons.circle,
              color: blue,
              size: 7,
              semanticLabel: 'Belum dibaca',
            ),
    ),
  );
}
