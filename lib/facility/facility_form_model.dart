/// Formulir kertas Building & Facility yang dilampirkan ke work order.
library;

enum FacilityFormType {
  damage('Laporan kerusakan', '008'),
  purchase('Permintaan barang/jasa', '007');

  const FacilityFormType(this.label, this.code);

  final String label;

  /// Nomor formulir kertas.
  final String code;

  String get title => 'Form $code · $label';
}

/// Unit pelaksana pada kepala formulir.
const facilityFormUnits = ['ENG', 'BIO', 'HSE', 'GSO', 'LAU'];

/// Keperluan permintaan barang/jasa (form 007).
enum FacilityPurpose {
  operational('Operasional'),
  newItem('Pengadaan baru'),
  other('Lainnya');

  const FacilityPurpose(this.label);

  final String label;
}

/// Jumlah kotak lampiran yang bisa dicentang di formulir kertas.
const facilityFormAttachmentBoxes = 4;

/// Satu baris tabel barang: nama, spesifikasi, jumlah, keterangan.
typedef FacilityFormItem = ({
  String name,
  String spec,
  String qty,
  String extra,
});

/// Isi formulir. Field yang tidak dipakai jenis formulirnya dibiarkan
/// kosong; field yang tidak dikenal aplikasi disimpan di [unknown] dan
/// dikirim kembali apa adanya.
class FacilityFormData {
  const FacilityFormData({
    this.date,
    this.unit,
    this.requesterName,
    this.technicianName,
    this.reporterUnit,
    this.location,
    this.assetName,
    this.assetBrand,
    this.assetSn,
    this.chronology,
    this.analysis,
    this.estimateDate,
    this.purpose,
    this.purposeNote,
    this.items = const [],
    this.attachments = const [],
    this.unknown = const {},
  });

  final DateTime? date;
  final String? unit;
  final String? requesterName;
  final String? technicianName;

  // Form 008.
  final String? reporterUnit;
  final String? location;
  final String? assetName;
  final String? assetBrand;
  final String? assetSn;
  final String? chronology;
  final String? analysis;
  final DateTime? estimateDate;

  // Form 007.
  final FacilityPurpose? purpose;
  final String? purposeNote;

  final List<FacilityFormItem> items;

  /// Nomor kotak lampiran yang dicentang (0–3).
  final List<int> attachments;
  final Map<String, dynamic> unknown;
}

class FacilityForm {
  const FacilityForm({
    this.id,
    required this.type,
    required this.data,
    this.updatedAt,
    this.author,
  });

  /// Null untuk formulir baru yang belum disimpan.
  final int? id;
  final FacilityFormType type;
  final FacilityFormData data;
  final DateTime? updatedAt;
  final String? author;
}
