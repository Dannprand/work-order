/// Data work order Building & Facility yang dipakai alur petugas. Tiket
/// umum tidak memilikinya.
library;

/// Skala pekerjaan.
enum FacilityScale {
  minor('Kecil'),
  moderate('Sedang'),
  major('Besar');

  const FacilityScale(this.label);

  final String label;
}

/// Jenis pekerjaan yang umum; server bisa mengirim daftar lain di `options`.
const defaultJobTypes = ['Preventive', 'Corrective', 'Additional'];

/// Klasifikasi yang diisi petugas saat mengambil atau mengubah work order.
/// [priority] memakai nilai server: normal | urgent | development.
typedef FacilityClassification = ({
  String jobType,
  String priority,
  String? scope,
  String? scopeEngineering,
  FacilityScale? scale,
  String? inventoryNo,
});

/// Isi work order apa adanya dari server, untuk prefill edit penuh dan
/// menentukan siapa boleh bertindak.
class FacilityJobInfo {
  const FacilityJobInfo({
    required this.description,
    required this.status,
    this.location,
    this.floor,
    this.jobType,
    this.priority = 'normal',
    this.scope,
    this.scopeEngineering,
    this.scale,
    this.inventoryNo,
    this.inventoryName,
    this.analysis,
    this.progressNote,
    this.openedAt,
    this.doneAt,
  });

  final String description;

  /// Status server: open | in_progress | done.
  final String status;
  final String? location;
  final String? floor;
  final String? jobType;
  final String priority;
  final String? scope;
  final String? scopeEngineering;
  final FacilityScale? scale;
  final String? inventoryNo;
  final String? inventoryName;
  final String? analysis;
  final String? progressNote;

  /// Dikirim kembali apa adanya saat edit penuh agar tidak terhapus.
  final String? openedAt;
  final String? doneAt;

  FacilityClassification get classification => (
    jobType: jobType ?? defaultJobTypes.first,
    priority: priority,
    scope: scope,
    scopeEngineering: scopeEngineering,
    scale: scale,
    inventoryNo: inventoryNo,
  );
}

/// Pilihan dari `GET /facility-jobs` (`options`).
class FacilityJobOptions {
  const FacilityJobOptions({
    this.jobTypes = defaultJobTypes,
    this.scopes = const [],
    this.locations = const [],
    this.floors = const [],
    this.inventory = const [],
  });

  final List<String> jobTypes;
  final List<String> scopes;
  final List<String> locations;
  final List<String> floors;

  /// Barang inventaris yang bisa ditautkan: nomor dan nama.
  final List<({String no, String name})> inventory;
}

/// Urutan daftar work order yang didukung server.
enum FacilityJobSort {
  newest('Terbaru'),
  oldest('Terlama'),
  updated('Terakhir diperbarui'),
  done('Terakhir selesai');

  const FacilityJobSort(this.label);

  final String label;
}

/// Filter daftar work order; null berarti semua.
class FacilityJobFilter {
  const FacilityJobFilter({
    this.status,
    this.jobType,
    this.scope,
    this.scale,
    this.floor,
    this.sort = FacilityJobSort.newest,
  });

  /// Status server: open | in_progress | done.
  final String? status;
  final String? jobType;
  final String? scope;
  final FacilityScale? scale;
  final String? floor;
  final FacilityJobSort sort;

  int get activeCount =>
      [jobType, scope, scale, floor].where((value) => value != null).length;

  FacilityJobFilter withStatus(String? status) => FacilityJobFilter(
    status: status,
    jobType: jobType,
    scope: scope,
    scale: scale,
    floor: floor,
    sort: sort,
  );
}
