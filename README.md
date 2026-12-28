# Adika Mobile

Pratinjau interaktif Flutter Material 3 untuk [MUI-01 sampai MUI-16](../docs/mobile-mockup-tasks.md). Data sintetis hanya hidup selama proses aplikasi berjalan. Gunakan akun contoh. Jangan masukkan kredensial, data pribadi, atau bukti asli.

## Menjalankan

Aplikasi selalu dimulai dengan tema terang, termasuk saat perangkat memakai mode gelap. Tema gelap tetap tersedia untuk pengujian melalui `ThemeMode.dark`.

Gunakan Flutter 3.44.9 dengan Dart 3.12.2 atau versi kompatibel. Dari folder `mobile` jalankan

```sh
flutter pub get
flutter run -d chrome
```

Gunakan `flutter run` untuk memilih perangkat Android atau iOS. Untuk menguji sendiri alur publik, tambahkan `?qr=demo` pada URL awal Flutter Web atau tekan **Lapor tanpa login**.

Masuk dengan username **demo**, kata sandi **demo**, dan OTP **123456**. Kode pemulihan simulasi adalah **DEMO**. Data contoh memakai 28 Des 2026 WIB. Pilih PT pertama agar seluruh modul terlihat. Buka **Lihat semua** untuk pantauan tim dan antrean persetujuan. Ketuk nama PT untuk pindah konteks. PT kedua tidak memiliki akses atasan atau unduh PDF.

| Username contoh | Skenario |
| --- | --- |
| baru | Pratinjau aktivasi Authenticator dengan ilustrasi QR |
| tunggal | Langsung masuk ke satu PT setelah OTP |
| gagal, limit, error | Respons 401, 429 dan kegagalan layanan |
| denied, outside, inaccurate | Izin perangkat ditolak, di luar radius, GPS tidak akurat |
| offline | Antrean lokal simulasi dan kegagalan sinkronisasi |
| macet | Pengajuan kasbon diblok karena tunggakan |

Di Bantuan Absen, empat nama berturut-turut menguji kuota tersedia, kuota habis, hari sudah dihitung dan konfigurasi kosong. Ketuk slot kamera pada komplain untuk menambahkan bukti contoh.

## Cakupan

| Fase | ID | Implementasi |
| --- | --- | --- |
| 0 | MUI-01–02 | `lib/app/theme`, `lib/core/widgets`, Plus Jakarta Sans lokal berlisensi OFL, mode terang dan gelap, lima state dan format Indonesia |
| 1 | MUI-03–05 | `features/auth.dart` untuk login, OTP, pemulihan dan pemilihan PT |
| 2 | MUI-06–08 | `features/attendance.dart` untuk beranda, pengambilan absen, riwayat per bulan, detail dan antrean |
| 3 | MUI-09–11 | `features/operations.dart` untuk bantuan, pengajuan, persetujuan, filter tim dan tinjauan koreksi |
| 4 | MUI-12–13 | `features/finance.dart` untuk kasbon, reservasi limit, pelunasan dan rincian slip |
| 5 | MUI-14–16 | `features/account.dart` dan `features/reports.dart` untuk notifikasi, profil, tiket internal dan alur laporan QR publik |

Pratinjau [login](previews/login.png), [beranda](previews/home.png), [keuangan](previews/finance.png), dan [profil gelap](previews/profile.png) dirender dari widget pada ukuran 390 × 844. Gunakan wordmark teks ADIKA sampai aset logo resmi tersedia. MUI-16 disediakan di Flutter Web untuk evaluasi dalam folder ini. Rute Next.js UI-27 dan deployment domain publik tetap terpisah.

## Batas integrasi

- `lib/main.dart` menyuntikkan `DemoGateway` dari `lib/demo.dart`. Implementasi jaringan nantinya mengikuti `Gateway`, `Workspace`, dan `PublicReport` di `lib/core/gateway.dart`. Model ini merupakan kontrak presentasi lokal. Kontrak OpenAPI belum tersedia di repo saat implementasi.
- Petakan respons bootstrap, membership, menu, capability dan `allowed_actions` ke model presentasi. Abaikan menu yang tidak dikenal. Setiap PT memakai konteks baru. Server harus memvalidasi sesi, scope, ownership, aksi dan larangan self-approval setiap kali. Jangan gunakan fixture untuk otorisasi. Petakan kegagalan ke `ApiFailure`. Mutasi yang gagal kembali ke formulir tanpa dikirim ulang otomatis.
- Sambungkan login, enrollment/recovery, penyimpanan sesi aman dan revokasi. Hilangkan petunjuk akun demo dan semua jalur simulasi sebelum rilis. Kamera, GPS, pengaturan perangkat, verifikasi wajah, bukti foto, CAPTCHA, unggah R2, PDF dan tautan sementara hanya berupa interaksi contoh. Ganti jumlah foto dan indikator lampiran dengan referensi berkas hasil finalisasi server. Token publik contoh tidak rahasia dan tidak layak untuk produksi.
- Data contoh memakai antrean memori terpisah per akun dan PT. Belum ada persistensi tahan restart, worker, retry idempoten, payroll nyata atau pelacakan tiket di luar sesi. Kalkulasi hari kerja dan reservasi di fixture hanya untuk demonstrasi. Semua aturan efektif dan transaksi harus berasal dari backend.
- Dependensi aplikasi meliputi Flutter, lokalisasi Flutter, intl dan cupertino_icons untuk kontrol adaptif iOS. Tidak ada migrasi database, konfigurasi layanan, akses sensor, atau perubahan backend.

## Verifikasi

```sh
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test
flutter test --update-goldens tool/previews.dart
flutter build web
flutter build apk --debug
```

Widget test meliputi ukuran ponsel dan tablet, orientasi lanskap, skala teks 2×, tema terang dan gelap, izin, transaksi contoh, serta lintasan login dan QR. Uji perangkat fisik, pembaca layar, integrasi API, dan build iOS di macOS masih diperlukan.
