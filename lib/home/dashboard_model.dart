import '../request/request_model.dart';

/// Satu angka berlabel, misalnya "Dipinjam 3".
typedef DashboardFigure = ({String label, int value});

/// Isi `GET /dashboard`. Bagian yang tidak dikirim server dibiarkan
/// kosong dan tidak ditampilkan.
class DashboardStats {
  const DashboardStats({
    required this.isFacility,
    this.statusCounts = const {},
    this.untaken,
    this.myTasks,
    this.hours = const [],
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

  /// Tiket masuk per jam: 24 angka, indeks = jam. Kosong bila tidak dikirim.
  final List<int> hours;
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
      hours.isEmpty &&
      loans.isEmpty &&
      inventory.isEmpty &&
      itAssets.isEmpty &&
      facilityJobs.isEmpty;
}
