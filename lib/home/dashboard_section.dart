import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../request/request_model.dart';
import '../request/request_widgets.dart' show StatusSpread;
import '../shared/helpdesk_controller.dart';
import '../shared/ui.dart';
import 'dashboard_model.dart';

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _shortDate(DateTime day) => '${day.day} ${_shortMonths[day.month - 1]}';

/// Statistik unit dari `GET /dashboard` untuk staf dan Super Admin:
/// periode, angka utama, sebaran status, volume harian, peminjaman atau
/// kondisi inventaris. Bagian yang tidak dikirim server tidak ditampilkan.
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

  Widget _periods() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (index, period) in DashboardPeriod.values.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          FilterChoiceChip(
            key: ValueKey('dashboard-period-${period.name}'),
            label: period.label,
            selected: _controller.dashboardPeriod == period,
            onSelected: () => _controller.loadDashboard(period),
          ),
        ],
      ],
    ),
  );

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
          subtitle: 'Semua $noun unit Anda',
        ),
        _periods(),
        const SizedBox(height: 12),
        if (stats == null && error != null)
          _Retry(message: error, onRetry: _controller.loadDashboard)
        else if (stats == null)
          const _Loading()
        else ...[
          if (error != null) ...[
            _Retry(message: error, onRetry: _controller.loadDashboard),
            const SizedBox(height: 10),
          ],
          // Angka lama tetap tampil, diredupkan, selama periode baru dimuat.
          AnimatedOpacity(
            opacity: _controller.dashboardLoading ? 0.5 : 1,
            duration: const Duration(milliseconds: 150),
            child: stats.isEmpty
                ? const InlineNotice(
                    'Belum ada statistik untuk periode ini.',
                    icon: Icons.insights_outlined,
                  )
                : _Stats(stats: stats, noun: noun),
          ),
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

class _Stats extends StatelessWidget {
  const _Stats({required this.stats, required this.noun});

  final DashboardStats stats;
  final String noun;

  @override
  Widget build(BuildContext context) {
    final headline = <DashboardFigure>[
      if (stats.statusCounts.isNotEmpty)
        (label: 'Total $noun', value: stats.total),
      if (stats.untaken case final untaken?)
        (label: 'Belum diambil', value: untaken),
      if (stats.myTasks case final mine?) (label: 'Tugas saya', value: mine),
    ];
    final blocks = <Widget>[
      if (headline.isNotEmpty || stats.statusCounts.isNotEmpty)
        _Card(
          children: [
            if (headline.isNotEmpty) _FigureRow(figures: headline),
            if (stats.statusCounts.isNotEmpty) ...[
              const SizedBox(height: 12),
              StatusSpread(counts: stats.statusCounts),
              const SizedBox(height: 10),
              _StatusLegend(counts: stats.statusCounts),
            ],
          ],
        ),
      if (stats.volume.isNotEmpty)
        _Card(
          children: [_VolumeChart(days: stats.volume, noun: noun)],
        ),
      if (stats.loans.isNotEmpty)
        _Card(
          title: 'Peminjaman barang',
          children: [_FigureRow(figures: stats.loans)],
        ),
      if (stats.inventory.isNotEmpty)
        _Card(
          title: 'Kondisi inventaris',
          children: [_FigureRow(figures: stats.inventory)],
        ),
      if (stats.itAssets.isNotEmpty)
        _Card(
          title: 'Barang IT',
          children: [_FigureRow(figures: stats.itAssets)],
        ),
      if (stats.facilityJobs.isNotEmpty)
        _Card(
          title: 'Work order Building & Facility',
          children: [_FigureRow(figures: stats.facilityJobs)],
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, block) in blocks.indexed) ...[
          if (index > 0) const SizedBox(height: 10),
          block,
        ],
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: cardSurface,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Text(title!, style: AppText.label),
            const SizedBox(height: 8),
          ],
          ...children,
        ],
      ),
    ),
  );
}

/// Baris angka berlabel. Lebih dari tiga angka dibungkus ke baris baru.
class _FigureRow extends StatelessWidget {
  const _FigureRow({required this.figures});

  final List<DashboardFigure> figures;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Empat angka dibagi 2 + 2, bukan 3 + 1.
      final perRow = figures.length == 4 ? 2 : math.min(figures.length, 3);
      final width = (constraints.maxWidth - (perRow - 1) * 12) / perRow;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final figure in figures)
            SizedBox(
              width: width,
              child: Semantics(
                label: '${figure.label}: ${figure.value}',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${figure.value}', style: AppText.count),
                    const SizedBox(height: 2),
                    Text(
                      figure.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.meta,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Angka per status di bawah bilah sebaran: ikon dan label, bukan warna saja.
class _StatusLegend extends StatelessWidget {
  const _StatusLegend({required this.counts});

  final Map<TicketStatus, int> counts;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 14,
    runSpacing: 6,
    children: [
      for (final status in TicketStatus.values)
        if (counts[status] case final count?)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(status.icon, size: 14, color: status.color),
              const SizedBox(width: 4),
              Text('${status.label} $count', style: AppText.meta),
            ],
          ),
    ],
  );
}

/// Satu batang grafik: satu hari, atau satu minggu/bulan bila periodenya
/// panjang agar batang tidak terlalu tipis.
typedef _Bucket = ({DateTime start, DateTime end, int count});

List<_Bucket> _buckets(List<DashboardDay> days) {
  final span = days.last.day.difference(days.first.day).inDays + 1;
  DateTime keyOf(DateTime day) => switch (span) {
    > 92 => DateTime(day.year, day.month),
    > 31 => DateTime(day.year, day.month, day.day - (day.weekday - 1)),
    _ => DateTime(day.year, day.month, day.day),
  };
  final buckets = <DateTime, _Bucket>{};
  for (final day in days) {
    final key = keyOf(day.day);
    final current = buckets[key];
    buckets[key] = (
      start: current?.start ?? day.day,
      end: day.day,
      count: (current?.count ?? 0) + day.count,
    );
  }
  return buckets.values.toList();
}

class _VolumeChart extends StatefulWidget {
  const _VolumeChart({required this.days, required this.noun});

  final List<DashboardDay> days;
  final String noun;

  @override
  State<_VolumeChart> createState() => _VolumeChartState();
}

class _VolumeChartState extends State<_VolumeChart> {
  int? _selected;
  bool _showTable = false;

  late List<_Bucket> _data = _buckets(widget.days);

  @override
  void didUpdateWidget(_VolumeChart old) {
    super.didUpdateWidget(old);
    if (old.days != widget.days) {
      _data = _buckets(widget.days);
      _selected = null;
    }
  }

  String _range(_Bucket bucket) => bucket.start == bucket.end
      ? _shortDate(bucket.start)
      : '${_shortDate(bucket.start)}–${_shortDate(bucket.end)}';

  String get _unit {
    final span = widget.days.last.day.difference(widget.days.first.day).inDays;
    return switch (span + 1) {
      > 92 => 'per bulan',
      > 31 => 'per minggu',
      _ => 'per hari',
    };
  }

  @override
  Widget build(BuildContext context) {
    final peak = _data.indexed.reduce(
      (best, next) => next.$2.count > best.$2.count ? next : best,
    );
    final total = _data.fold(0, (sum, bucket) => sum + bucket.count);
    final selected = _selected == null ? null : _data[_selected!];
    final summary =
        'Grafik ${widget.noun} $_unit, ${_range((start: _data.first.start, end: _data.last.end, count: 0))}. '
        'Total $total, tertinggi ${peak.$2.count} pada ${_range(peak.$2)}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.noun[0].toUpperCase()}${widget.noun.substring(1)} $_unit',
          style: AppText.label,
        ),
        const SizedBox(height: 4),
        // Pembacaan angka di baris tetap, bukan tooltip melayang, agar
        // tidak tertutup jari.
        Text(
          selected == null
              ? 'Ketuk batang untuk melihat angkanya.'
              : '${_range(selected)}: ${selected.count} ${widget.noun}',
          key: const ValueKey('dashboard-volume-readout'),
          style: AppText.meta.copyWith(color: selected == null ? muted : ink),
        ),
        const SizedBox(height: 10),
        Semantics(
          label: summary,
          excludeSemantics: true,
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              key: const ValueKey('dashboard-volume-chart'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) {
                final slot = constraints.maxWidth / _data.length;
                final index = (details.localPosition.dx / slot).floor().clamp(
                  0,
                  _data.length - 1,
                );
                setState(() => _selected = _selected == index ? null : index);
              },
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => CustomPaint(
                  size: Size(constraints.maxWidth, 112),
                  painter: _ColumnsPainter(
                    counts: [for (final bucket in _data) bucket.count],
                    peak: peak.$1,
                    selected: _selected,
                    progress: progress,
                    labelStyle: AppText.caption.copyWith(color: ink),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            children: [
              Text(_shortDate(_data.first.start), style: AppText.caption),
              const Spacer(),
              Text(_shortDate(_data.last.end), style: AppText.caption),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => setState(() => _showTable = !_showTable),
            child: Text(_showTable ? 'Sembunyikan angka' : 'Lihat angka'),
          ),
        ),
        if (_showTable)
          for (final bucket in _data.reversed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(_range(bucket), style: AppText.meta)),
                  Text('${bucket.count}', style: AppText.bodySmall),
                ],
              ),
            ),
      ],
    );
  }
}

/// Kolom satu warna dari satu garis dasar: maksimal 24px, ujung atas
/// membulat 4px, celah 2px antarkolom. Hanya kolom tertinggi yang diberi
/// angka; angka lain lewat ketukan atau tabel.
class _ColumnsPainter extends CustomPainter {
  _ColumnsPainter({
    required this.counts,
    required this.peak,
    required this.selected,
    required this.progress,
    required this.labelStyle,
  });

  final List<int> counts;
  final int peak;
  final int? selected;
  final double progress;
  final TextStyle labelStyle;

  static const _labelSpace = 16.0;

  @override
  void paint(Canvas canvas, Size size) {
    final baseline = size.height - 1;
    final maxCount = math.max(1, counts[peak]);
    final slot = size.width / counts.length;
    final width = math.min(24.0, math.max(1.0, slot - 2));
    final plotHeight = baseline - _labelSpace;

    canvas.drawLine(
      Offset(0, baseline + 0.5),
      Offset(size.width, baseline + 0.5),
      Paint()
        ..color = ticketLine
        ..strokeWidth = 1,
    );

    for (final (index, count) in counts.indexed) {
      if (count == 0) continue;
      final height = math.max(2.0, plotHeight * count / maxCount * progress);
      final left = index * slot + (slot - width) / 2;
      final rect = Rect.fromLTWH(left, baseline - height, width, height);
      final dimmed = selected != null && selected != index;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: Radius.circular(math.min(4, width / 2)),
          topRight: Radius.circular(math.min(4, width / 2)),
        ),
        Paint()..color = dimmed ? blue.withValues(alpha: 0.35) : blue,
      );
    }

    // Angka hanya di kolom tertinggi, atau kolom yang diketuk.
    final labelled = selected ?? peak;
    if (counts[labelled] > 0 && progress == 1) {
      final painter = TextPainter(
        text: TextSpan(text: '${counts[labelled]}', style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final height = plotHeight * counts[labelled] / maxCount;
      final centre = labelled * slot + slot / 2;
      painter.paint(
        canvas,
        Offset(
          (centre - painter.width / 2).clamp(0, size.width - painter.width),
          baseline - height - painter.height - 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_ColumnsPainter old) =>
      old.counts != counts ||
      old.selected != selected ||
      old.progress != progress ||
      old.peak != peak;
}
