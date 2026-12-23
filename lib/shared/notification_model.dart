/// Jenis notifikasi. Di Android menjadi kategori yang suaranya bisa diatur
/// pengguna satu per satu di pengaturan HP.
enum NotificationKind {
  ticket('Tiket & tugas', 'Tiket baru dan perubahan status'),
  message('Pesan chat', 'Pesan baru di percakapan tiket'),
  loan('Peminjaman', 'Perubahan status peminjaman barang');

  const NotificationKind(this.label, this.description);

  final String label;
  final String description;
}

typedef HelpdeskNotification = ({
  int id,
  NotificationKind kind,
  String title,
  String description,
  bool read,
  String ticketKey,
  DateTime at,
});
