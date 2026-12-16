import 'package:flutter/material.dart';

import '../loan/loan_pages.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'service_model.dart';
import 'service_pages.dart';

/// Tombol plus bulat di kanan bawah, dipakai di Beranda dan tab Tiket. Saat
/// diketuk muncul pilihan tujuan tiket per unit dan pinjam barang.
class CreateTicketMenu extends StatefulWidget {
  const CreateTicketMenu({
    super.key,
    required this.controller,
    required this.onCreated,
  });

  final HelpdeskController controller;

  /// Dipanggil setelah tiket terkirim.
  final VoidCallback onCreated;

  @override
  State<CreateTicketMenu> createState() => _CreateTicketMenuState();
}

class _CreateTicketMenuState extends State<CreateTicketMenu> {
  bool _open = false;

  void _toggle() => setState(() => _open = !_open);

  void _pick(VoidCallback action) {
    setState(() => _open = false);
    action();
  }

  Widget _option({
    Key? key,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) => FilledButton.icon(
    key: key,
    onPressed: () => _pick(onTap),
    style: FilledButton.styleFrom(
      backgroundColor: color,
      foregroundColor: color == stone ? ink : Colors.white,
      minimumSize: const Size(0, 48),
      elevation: 3,
      textStyle: AppText.action,
    ),
    icon: Icon(icon, size: 18),
    label: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    final units = widget.controller.serviceUnits;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    // Tombol kembali menutup menu lebih dulu.
    return PopScope(
      canPop: !_open,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _toggle();
      },
      child: Stack(
        children: [
          if (_open)
            Positioned.fill(
              child: Semantics(
                button: true,
                label: 'Tutup menu',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggle,
                  child: ColoredBox(color: pageSurface.withValues(alpha: 0.85)),
                ),
              ),
            ),
          Positioned(
            right: pageInset,
            bottom: 12,
            left: pageInset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                AnimatedSwitcher(
                  duration: duration,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.15),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: !_open
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 10,
                          children: [
                            for (final unit in units)
                              _option(
                                key: ValueKey('create-unit-${unit.name}'),
                                label: 'Tiket ke ${unit.name}',
                                icon: unit.icon,
                                color: unitColor(unit),
                                onTap: () => startNewTicket(
                                  context,
                                  widget.controller,
                                  unit: unit,
                                  onCreated: widget.onCreated,
                                ),
                              ),
                            if (units.isEmpty)
                              const Text(
                                'Belum ada unit yang menerima tiket.',
                                style: AppText.meta,
                              ),
                            _option(
                              label: 'Pinjam barang',
                              icon: Icons.inventory_2_outlined,
                              color: stone,
                              onTap: () => pushPage(
                                context,
                                LoanCatalogPage(controller: widget.controller),
                              ),
                            ),
                          ],
                        ),
                ),
                IconButton.filled(
                  key: const ValueKey('create-menu'),
                  tooltip: _open ? 'Tutup menu' : 'Buat tiket atau pinjam',
                  onPressed: _toggle,
                  style: IconButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    fixedSize: const Size.square(52),
                    elevation: 3,
                  ),
                  icon: AnimatedRotation(
                    turns: _open ? 0.125 : 0,
                    duration: duration,
                    child: const Icon(Icons.add_rounded, size: 28),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
