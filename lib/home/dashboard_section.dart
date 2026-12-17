import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../request/request_model.dart';
import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'dashboard_model.dart';

/// Warna bilah dan potongan donat di atas bidang biru, per status.
Color _onBlue(TicketStatus status) => switch (status) {
  TicketStatus.open => apricot,
  TicketStatus.done => slateSuccess,
  _ => slateSignal,
};

/// Statistik unit hari ini dari `GET /dashboard` untuk staf dan Super Admin:
/// sebaran status, tiket masuk per jam, peminjaman dan inventaris. Bagian
/// yang tidak dikirim server tidak ditampilkan.
class DashboardSection extends StatefulWidget {
  const DashboardSection({super.key, required this.controller});

  final HelpdeskController controller;

  @override
  State<DashboardSection> createState() => _DashboardSectionState();
}

class _DashboardSectionState extends State<DashboardSection> {
  HelpdeskController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _loadIfNeeded();
  }

  /// State dipakai ulang saat controller berganti (mis. keluar lalu masuk
  /// sebagai orang lain), jadi pengecekan diulang di sini.
  @override
  void didUpdateWidget(DashboardSection old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) _loadIfNeeded();
  }

  void _loadIfNeeded() {
    final controller = _controller;
    if (controller.dashboard != null || controller.dashboardLoading) return;
    // Setelah frame ini, agar notifyListeners tidak jatuh di tengah build.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => controller.loadDashboard(),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) => _content(),
  );

  Widget _content() {
    final stats = _controller.dashboard;
    final error = _controller.dashboardError;
    final noun = stats?.isFacility ?? false ? 'work order' : 'tiket';
    return Column(
      key: const ValueKey('dashboard-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: stats?.isFacility ?? false
              ? 'Statistik work order'
              : 'Statistik unit',
          subtitle: 'Hari ini, semua $noun unit Anda',
        ),
        if (stats == null && error != null)
          _Retry(message: error, onRetry: _controller.loadDashboard)
        else if (stats == null)
          const _Loading()
        else ...[
          if (error != null) ...[
            _Retry(message: error, onRetry: _controller.loadDashboard),
            const SizedBox(height: 10),
          ],
          if (stats.isEmpty)
            const InlineNotice(
              'Belum ada statistik untuk hari ini.',
              icon: Icons.insights_outlined,
            )
          else
            _Stats(stats: stats, noun: noun),
        ],
      ],
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 20),
    child: Center(
      child: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      ),
    ),
  );
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          'Statistik gagal dimuat. $message',
          style: AppText.meta.copyWith(color: danger),
        ),
      ),
      TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
    ],
  );
}

/// Menjalankan animasi 0 → 1 saat widget pertama kali masuk layar, bukan saat
/// halaman dibuka, agar grafik di bawah lipatan tetap terlihat tumbuh.
class _Reveal extends StatefulWidget {
  const _Reveal({required this.builder});

  final Widget Function(BuildContext context, double progress) builder;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_check);
    _position = Scrollable.maybeOf(context)?.position;
    _position?.addListener(_check);
    if (MediaQuery.disableAnimationsOf(context)) _animation.value = 1;
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (!mounted || !_animation.isDismissed) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top < MediaQuery.sizeOf(context).height - 90) _animation.forward();
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _animation,
    builder: (context, _) => widget.builder(
      context,
      Curves.easeOutCubic.transform(_animation.value),
    ),
  );
}

class _Stats extends StatelessWidget {
  const _Stats({required this.stats, required this.noun});

  final DashboardStats stats;
  final String noun;

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[
      if (stats.statusCounts.isNotEmpty ||
          stats.untaken != null ||
          stats.myTasks != null)
        _Hero(stats: stats, noun: noun),
      if (stats.hours.isNotEmpty) _HourChart(hours: stats.hours, noun: noun),
      if (stats.loans.isNotEmpty)
        _Breakdown(title: 'Peminjaman barang', figures: stats.loans),
      if (stats.inventory.isNotEmpty)
        _Breakdown(title: 'Kondisi inventaris', figures: stats.inventory),
      if (stats.itAssets.isNotEmpty)
        _Breakdown(title: 'Barang ICT', figures: stats.itAssets),
      if (stats.facilityJobs.isNotEmpty)
        _Breakdown(
          title: 'Work order Building & Facility',
          figures: stats.facilityJobs,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: blocks,
    );
  }
}

/// Bidang biru: donat sebaran status dengan total di tengah, legenda
/// berangka, lalu yang belum diambil dan tugas saya.
class _Hero extends StatelessWidget {
  const _Hero({required this.stats, required this.noun});

  final DashboardStats stats;
  final String noun;

  Widget _figure(String label, int value) => Expanded(
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: AppText.figure.copyWith(color: Colors.white, fontSize: 26),
          ),
          const SizedBox(height: 4),
          Text(label, style: AppText.meta.copyWith(color: Colors.white)),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final counts = [
      for (final status in TicketStatus.values)
        if (stats.statusCounts[status] case final count?) (status, count),
    ];
    return Material(
      color: blue,
      elevation: cardElevation,
      shadowColor: cardShadow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(AppRadius.card),
          topRight: Radius.circular(48),
          bottomLeft: Radius.circular(AppRadius.card),
          bottomRight: Radius.circular(AppRadius.card),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (counts.isNotEmpty)
              Row(
                children: [
                  SizedBox.square(
                    dimension: 128,
                    child: _Reveal(
                      builder: (context, progress) => CustomPaint(
                        painter: _DonutPainter(
                          slices: [
                            for (final (status, count) in counts)
                              (color: _onBlue(status), value: count),
                          ],
                          progress: progress,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${stats.total}',
                                style: AppText.figure.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Total $noun',
                                textAlign: TextAlign.center,
                                style: AppText.caption.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        for (final (status, count) in counts)
                          Row(
                            children: [
                              Icon(
                                status.icon,
                                size: 16,
                                color: _onBlue(status),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  '${status.label} $count',
                                  style: AppText.bodySmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            if (stats.untaken != null || stats.myTasks != null) ...[
              if (counts.isNotEmpty)
                Divider(
                  height: 28,
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              Row(
                children: [
                  if (stats.untaken case final untaken?)
                    _figure('Belum diambil', untaken),
                  if (stats.myTasks case final mine?)
                    _figure('Tugas saya', mine),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.slices, required this.progress});

  final List<({Color color, int value})> slices;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 14.0;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      paint..color = Colors.white.withValues(alpha: 0.16),
    );
    final visible = [
      for (final slice in slices)
        if (slice.value > 0) slice,
    ];
    final total = visible.fold(0, (sum, slice) => sum + slice.value);
    if (total == 0) return;
    final gap = visible.length > 1 ? 0.05 : 0.0;
    var start = -math.pi / 2;
    for (final slice in visible) {
      final sweep = math.pi * 2 * slice.value / total * progress;
      canvas.drawArc(
        rect,
        start,
        math.max(0, sweep - gap),
        false,
        paint..color = slice.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress || old.slices != slices;
}

String _hourLabel(int hour) => '${hour.toString().padLeft(2, '0')}.00';

/// Tiket yang masuk hari ini per jam. Ketuk batang untuk membaca angkanya.
class _HourChart extends StatefulWidget {
  const _HourChart({required this.hours, required this.noun});

  /// 24 angka, indeks = jam.
  final List<int> hours;
  final String noun;

  @override
  State<_HourChart> createState() => _HourChartState();
}

class _HourChartState extends State<_HourChart> {
  int? _selected;

  void _select(double dx, double width) {
    final hour = (dx / width * widget.hours.length).floor().clamp(
      0,
      widget.hours.length - 1,
    );
    if (hour == _selected) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = hour);
  }

  @override
  Widget build(BuildContext context) {
    final hours = widget.hours;
    final total = hours.fold(0, (sum, count) => sum + count);
    var peak = 0;
    for (var hour = 1; hour < hours.length; hour++) {
      if (hours[hour] > hours[peak]) peak = hour;
    }
    final selected = _selected;
    final readout = total == 0
        ? 'Belum ada ${widget.noun} masuk hari ini.'
        : selected == null
        ? 'Paling ramai pukul ${_hourLabel(peak)}: '
              '${hours[peak]} ${widget.noun}'
        : 'Pukul ${_hourLabel(selected)}: ${hours[selected]} ${widget.noun}';
    return DecoratedBox(
      decoration: cardSurface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Masuk per jam', style: AppText.section),
            const SizedBox(height: 4),
            Text(
              readout,
              key: const ValueKey('dashboard-hour-readout'),
              style: AppText.meta,
            ),
            if (total > 0) ...[
              const SizedBox(height: 14),
              Semantics(
                label:
                    'Grafik ${widget.noun} masuk per jam hari ini. '
                    'Total $total, paling ramai pukul ${_hourLabel(peak)}.',
                excludeSemantics: true,
                child: LayoutBuilder(
                  builder: (context, constraints) => GestureDetector(
                    key: const ValueKey('dashboard-hour-chart'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) =>
                        _select(details.localPosition.dx, constraints.maxWidth),
                    onHorizontalDragUpdate: (details) =>
                        _select(details.localPosition.dx, constraints.maxWidth),
                    child: _Reveal(
                      builder: (context, progress) => CustomPaint(
                        size: Size(constraints.maxWidth, 132),
                        painter: _HoursPainter(
                          hours: hours,
                          highlight: selected ?? peak,
                          dimOthers: selected != null,
                          progress: progress,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ketuk atau geser grafik untuk melihat tiap jam.',
                style: AppText.caption,
              ),
              const SizedBox(height: 6),
              ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final hour in const [0, 6, 12, 18, 23])
                      Text(_hourLabel(hour), style: AppText.caption),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Batang kapsul per jam di atas jalur pucat. Jam tersorot berwarna emas,
/// melebar, dan diberi gelembung angka; batang tumbuh berurutan dari kiri.
class _HoursPainter extends CustomPainter {
  const _HoursPainter({
    required this.hours,
    required this.highlight,
    required this.dimOthers,
    required this.progress,
  });

  final List<int> hours;
  final int highlight;
  final bool dimOthers;
  final double progress;

  static const _bubbleSpace = 30.0;

  @override
  void paint(Canvas canvas, Size size) {
    final slot = size.width / hours.length;
    final width = math.max(3.0, slot - 4);
    final maxCount = math.max(1, hours.reduce(math.max));
    final plot = size.height - _bubbleSpace;
    var top = plot;
    for (final (hour, count) in hours.indexed) {
      final selected = hour == highlight;
      final barWidth = selected ? width + 3 : width;
      final left = hour * slot + (slot - barWidth) / 2;
      final radius = Radius.circular(barWidth / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, _bubbleSpace, barWidth, plot),
          radius,
        ),
        Paint()..color = selected ? softBlue : mist,
      );
      if (count == 0) continue;
      final grow = (progress * 1.6 - hour / hours.length * 0.6).clamp(0.0, 1.0);
      final height = math.max(barWidth, plot * count / maxCount) * grow;
      if (selected) top = plot - height;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, size.height - height, barWidth, height),
          radius,
        ),
        Paint()
          ..color = selected
              ? apricot
              : blue.withValues(alpha: dimOthers ? 0.45 : 1),
      );
    }
    if (progress < 1) return;

    final label = TextPainter(
      text: TextSpan(
        text: '${_hourLabel(highlight)} · ${hours[highlight]}',
        style: AppText.caption.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final width0 = label.width + 16;
    final centre = highlight * slot + slot / 2;
    final left = (centre - width0 / 2).clamp(0.0, size.width - width0);
    final bubble = Rect.fromLTWH(left, math.max(0, top), width0, 22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubble, const Radius.circular(11)),
      Paint()..color = ink,
    );
    label.paint(canvas, Offset(left + 8, bubble.center.dy - label.height / 2));
  }

  @override
  bool shouldRepaint(_HoursPainter old) =>
      old.progress != progress ||
      old.highlight != highlight ||
      old.dimOthers != dimOthers ||
      old.hours != hours;
}

/// Daftar angka berlabel dengan bilah tipis sebanding angkanya.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.title, required this.figures});

  final String title;
  final List<DashboardFigure> figures;

  static const _colors = [blue, success, apricot, slateSignal];

  @override
  Widget build(BuildContext context) {
    final largest = math.max(1, figures.map((f) => f.value).reduce(math.max));
    return DecoratedBox(
      decoration: cardSurface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _Reveal(
          builder: (context, progress) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppText.section),
              for (final (index, figure) in figures.indexed)
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(figure.label, style: AppText.meta),
                            ),
                            Text('${figure.value}', style: AppText.count),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ExcludeSemantics(
                          child: LinearProgressIndicator(
                            value: figure.value / largest * progress,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(3),
                            backgroundColor: mist,
                            color: _colors[index % _colors.length],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
