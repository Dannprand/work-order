import 'package:flutter/material.dart';

import '../loan/loan_pages.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/helpdesk_page_frame.dart';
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

class _CreateTicketMenuState extends State<CreateTicketMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _menu = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 180),
  );
  bool _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    _menu.duration = Duration(milliseconds: still ? 0 : 320);
    _menu.reverseDuration = Duration(milliseconds: still ? 0 : 180);
  }

  @override
  void dispose() {
    _menu.dispose();
    super.dispose();
  }

  void _setOpen(bool open) {
    setState(() => _open = open);
    open ? _menu.forward() : _menu.reverse();
  }

  void _toggle() => _setOpen(!_open);

  void _pick(VoidCallback action) {
    _setOpen(false);
    action();
  }

  /// Meletup dari arah tombol plus. Pilihan terdekat (urutan 0) muncul
  /// lebih dulu, yang lain menyusul.
  Widget _pop(int order, int count, Widget child) {
    final start = count < 2 ? 0.0 : 0.4 * order / (count - 1);
    final animation = CurvedAnimation(
      parent: _menu,
      curve: Interval(start, start + 0.6, curve: Curves.easeOutBack),
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      // easeOutBack melewati 1, opasitas tidak boleh.
      opacity: CurvedAnimation(
        parent: _menu,
        curve: Interval(start, start + 0.3),
      ),
      child: ScaleTransition(
        alignment: Alignment.centerRight,
        scale: Tween(begin: 0.4, end: 1.0).animate(animation),
        child: child,
      ),
    );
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
      foregroundColor: color == stone ? ink : onColor(color),
      minimumSize: const Size(0, 48),
      elevation: 3,
      side: rimSide,
      textStyle: AppText.action,
    ),
    icon: Icon(icon, size: 18),
    label: Text(label),
  );

  @override
  Widget build(BuildContext context) {
    final units = widget.controller.serviceUnits;
    final options = [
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
        Text('Belum ada unit yang menerima tiket.', style: AppText.meta),
      _option(
        label: 'Pinjam barang',
        icon: Icons.inventory_2_outlined,
        color: stone,
        onTap: () =>
            pushPage(context, LoanCatalogPage(controller: widget.controller)),
      ),
    ];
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
                  child: FadeTransition(
                    opacity: _menu,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            skyMiddle.withValues(alpha: 0),
                            skyMiddle.withValues(alpha: 0.86),
                            skyMiddle.withValues(alpha: 0.86),
                            skyMiddle.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.2, 0.9, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            right: pageInset,
            bottom: 12 + floatingNavSpace(context),
            left: pageInset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 10,
              children: [
                AnimatedBuilder(
                  animation: _menu,
                  // Tetap ada selama animasi tutup, lalu dibuang.
                  builder: (context, _) => !_open && _menu.isDismissed
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          spacing: 10,
                          children: [
                            for (final (index, option) in options.indexed)
                              _pop(
                                options.length - 1 - index,
                                options.length,
                                option,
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
                    foregroundColor: onColor(blue),
                    side: rimSide,
                    fixedSize: const Size.square(52),
                    elevation: 3,
                  ),
                  icon: AnimatedRotation(
                    turns: _open ? 0.125 : 0,
                    duration: _menu.duration!,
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
