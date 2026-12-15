import '../request/request_model.dart';

/// Periode statistik dashboard. Daftar terbuka di server selalu terkini,
/// hanya angka statistik yang mengikuti periode.
enum DashboardPeriod {
  month('Bulan ini'),
  last30('30 hari'),
  year('Tahun ini'),
  all('Semua');

  const DashboardPeriod(this.label);

  final String label;

  /// Rentang tanggal (inklusif) untuk [today]; null = tanpa batas.
  ({DateTime from, DateTime to})? range(DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    return switch (this) {
      month => (from: DateTime(day.year, day.month), to: day),
      last30 => (from: day.subtract(const Duration(days: 29)), to: day),
      year => (from: DateTime(day.year), to: day),
      all => null,
    };
  }
}

/// Satu angka berlabel, misalnya "Dipinjam 3".
typedef DashboardFigure = ({String label, int value});

/// Jumlah tiket atau work order per hari.
typedef DashboardDay = ({DateTime day, int count});

/// Isi `GET /dashboard`. Bagian yang tidak dikirim server dibiarkan
/// kosong dan tidak ditampilkan.
class DashboardStats {
  const DashboardStats({
    required this.isFacility,
    this.statusCounts = const {},
    this.untaken,
    this.myTasks,
    this.volume = const [],
    this.loans = const [],
    this.inventory = const [],
    this.itAssets = const [],
    this.facilityJobs = const [],
    this.serverTotal,
  });

  /// Mode Building & Facility: work order dan kondisi inventaris.
  final bool isFacility;

  /// Hitungan per status untuk seluruh unit, bukan hanya tugas saya.
  final Map<TicketStatus, int> statusCounts;

  /// Tiket atau work order yang belum diambil siapa pun (selalu terkini).
  final int? untaken;
  final int? myTasks;
  final List<DashboardDay> volume;
  final List<DashboardFigure> loans;
  final List<DashboardFigure> inventory;

  /// Barang inventaris IT: total, tersedia, dipinjam, lainnya.
  final List<DashboardFigure> itAssets;

  /// Ringkasan work order Building & Facility di dashboard tiket.
  final List<DashboardFigure> facilityJobs;

  /// `total` dari server; bila tidak ada, dijumlahkan dari [statusCounts].
  final int? serverTotal;

  int get total =>
      serverTotal ?? statusCounts.values.fold(0, (sum, count) => sum + count);

  bool get isEmpty =>
      statusCounts.isEmpty &&
      untaken == null &&
      myTasks == null &&
      volume.isEmpty &&
      loans.isEmpty &&
      inventory.isEmpty &&
      itAssets.isEmpty &&
      facilityJobs.isEmpty;
}
