import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final ValueChanged<String>? onOpen;

  // Sama dengan header halaman lain: biru, menekuk di bawah, judul putih.
  Widget _appBar(BuildContext context) => SliverAppBar(
    key: const ValueKey('notifications-sliver-app-bar'),
    pinned: true,
    floating: true,
    automaticallyImplyLeading: false,
    toolbarHeight: 78,
    titleSpacing: pageInset,
    backgroundColor: blue,
    // Awal lembar isi yang melengkung, sama dengan halaman lain.
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: pageSurface,
          borderRadius: sheetRadius,
        ),
        child: SizedBox(height: 24, width: double.infinity),
      ),
    ),
    systemOverlayStyle: SystemUiOverlayStyle.light,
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
              style: AppText.pageTitle.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _summary(int unread) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(pageInset, 0, pageInset, 12),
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
            onOpen?.call(item.ticketKey);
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
      // Bagian atas tidak diberi SafeArea: header biru mengisi bilah status.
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
    // Belum dibaca: garis biru. Sudah dibaca: garis tipis biasa.
    final shape = panelShape(
      side: BorderSide(
        color: unread ? blue : ticketLine,
        width: unread ? 1.4 : 1,
      ),
    );
    return Semantics(
      label: unread ? 'Belum dibaca' : null,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: ShapeDecoration(color: Colors.white, shape: shape),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LeadingIcon(kind.icon, color: kind.color),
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
                                style: AppText.section.copyWith(
                                  // Belum dibaca: bobot judul penuh; sudah
                                  // dibaca: satu tingkat lebih ringan.
                                  fontWeight: unread
                                      ? FontWeight.w600
                                      : FontWeight.w500,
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
                        const SizedBox(height: 4),
                        Text(formatTicketDate(item.at), style: AppText.meta),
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
