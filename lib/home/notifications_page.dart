import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../request/request_model.dart';
import '../request/request_page_shell.dart';
import '../request/request_widgets.dart' show formatTicketDate;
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
  final ValueChanged<HelpdeskNotification>? onOpen;

  // Sama dengan kepala halaman lain: putih, judul gelap.
  Widget _appBar(BuildContext context) => SliverAppBar(
    key: const ValueKey('notifications-sliver-app-bar'),
    pinned: true,
    floating: true,
    automaticallyImplyLeading: false,
    toolbarHeight: 78,
    titleSpacing: pageInset,
    backgroundColor: Colors.transparent,
    // Menutupi isi yang digulir dengan potongan latar halaman.
    flexibleSpace: const BackgroundSlice(child: SizedBox.expand()),
    systemOverlayStyle: statusBarStyle,
    surfaceTintColor: Colors.transparent,
    scrolledUnderElevation: 0,
    title: Row(
      children: [
        const BackCircleButton(),
        const SizedBox(width: 12),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'Notifikasi',
              style: AppText.pageTitle.copyWith(color: ink),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _summary(int unread) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(pageInset, 0, pageInset, 12),
    sliver: SliverToBoxAdapter(
      child: unread > 0
          ? Row(
              spacing: 8,
              children: [
                Text('Belum dibaca', style: AppText.section),
                CountBadge(unread, label: 'notifikasi'),
              ],
            )
          : Text('Semua sudah dibaca', style: AppText.section),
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
            onOpen?.call(item);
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
      // Bagian atas diurus SliverAppBar.
      child: SafeArea(
        top: false,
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
                            const SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                pageInset,
                                12,
                                pageInset,
                                24,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: EmptyCard(
                                  icon: Icons.notifications_none_rounded,
                                  title: 'Belum ada notifikasi',
                                  message: 'Pembaruan tiket Anda akan muncul di sini.',
                                ),
                              ),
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

// Status tiket ditentukan dari judul notifikasinya.
// Ikon dan warnanya mengikuti status tiket agar maknanya sama di semua halaman.
TicketStatus _statusOf(String title) {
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
    final unread = !item.read;
    final (icon, color) = switch (item.kind) {
      NotificationKind.message => (Icons.chat_bubble_outline_rounded, blue),
      NotificationKind.loan => (Icons.inventory_2_outlined, blue),
      NotificationKind.ticket => (
        _statusOf(item.title).icon,
        _statusOf(item.title).color,
      ),
    };
    return Semantics(
      label: unread ? 'Belum dibaca' : null,
      // Karcis seperti kartu tiket. Belum dibaca: isi biru muda dan tag.
      child: RecordCard(
        title: item.title,
        leading: LeadingIcon(icon, color: color),
        status: unread
            ? ExcludeSemantics(
                child: Tag('Baru', color: Colors.white, tint: deepFill(blue)),
              )
            : null,
        details: [
          HighlightText(
            item.description,
            // Keterangan tiket berbentuk "nomor · judul".
            highlight:
                item.kind == NotificationKind.loan ||
                    !item.description.contains(' · ')
                ? null
                : item.description.split(' · ').first,
            style: AppText.meta,
          ),
        ],
        footer: formatTicketDate(item.at),
        color: unread ? mist : fieldFill,
        stubColor: Color.alphaBlend(color.withValues(alpha: 0.14), pageSurface),
        onTap: onTap,
      ),
    );
  }
}
