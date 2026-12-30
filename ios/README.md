# Menyiapkan rilis iOS

Proyek ini disiapkan dari Windows dan belum pernah di-build untuk iOS. Hanya
untuk iPhone, posisi potret, minimal iOS 15.

## Sebelum memakai Mac

- [ ] Akun Apple Developer Program atas nama perusahaan.
- [ ] Alamat server HTTPS yang bisa dibuka peninjau Apple, dan akun uji untuk mereka.
- [ ] Aplikasi iOS di proyek Firebase dengan ID `com.ciputrahospital.helpdesk`; unduh `GoogleService-Info.plist`.
- [ ] Keputusan soal hapus akun: Apple mewajibkannya selama ada "Daftar akun".
- [ ] Halaman web kebijakan privasi.

## Di Mac

1. Pasang Xcode dan Flutter, lalu jalankan `flutter pub get` di folder proyek.
2. Buka `ios/Runner.xcworkspace`. Pada target Runner → Signing & Capabilities, pilih Team.
3. Tambahkan capability **Push Notifications**.
4. Seret `GoogleService-Info.plist` ke folder Runner di Xcode dan centang target Runner.
5. Buat kunci APNs (.p8) di akun Apple Developer, lalu unggah ke Firebase → Cloud Messaging.
6. Jalankan di iPhone fisik: `flutter run --release`, lalu periksa daftar di bawah.
7. Naikkan `version` di `pubspec.yaml`, lalu buat berkas rilis:
   `flutter build ipa --dart-define=API_BASE_URL=https://...`
8. Unggah `build/ios/ipa/*.ipa` dengan aplikasi Transporter. Uji lewat TestFlight dulu.

## Yang harus diperiksa di iPhone

- [ ] Layar pembuka: putih di mode terang, gelap di mode gelap, logo terlihat di keduanya.
- [ ] Layar tidak ikut berputar.
- [ ] Login, tutup, buka lagi: tetap masuk. Hapus aplikasi, pasang ulang: harus login lagi.
- [ ] Izin jaringan lokal, kamera, galeri, dan notifikasi muncul dalam bahasa Indonesia.
- [ ] Kirim foto dari kamera dan galeri.
- [ ] Notifikasi dan suaranya, saat aplikasi terbuka, di latar belakang, dan tertutup.
- [ ] Unduh PDF dan CSV lewat menu Bagikan.

Data yang dikumpulkan aplikasi tercatat di `Runner/PrivacyInfo.xcprivacy`. Samakan
isian App Privacy di App Store Connect dengan berkas itu, dan perbarui keduanya
bila aplikasi mulai mengumpulkan data lain.
