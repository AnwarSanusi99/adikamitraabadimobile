# Demo Adika Mobile di Vercel

Halaman utama menampilkan bingkai HP, akun contoh dan tombol mulai ulang. Pada layar selebar 760 piksel ke bawah atau setinggi 520 piksel ke bawah, aplikasi memenuhi layar. Semua interaksi memakai data simulasi di browser. Jangan masukkan informasi klien.

## 1. Siapkan paket statis

Jalankan dari PowerShell dengan Flutter dan Node.js tersedia. Lewati bagian ini jika memakai paket yang baru dibuat di `mobile/build/demo`.

```powershell
Set-Location C:\project\adika\mobile
rtk flutter build web --release --base-href /app/ --output build/demo/app --no-web-resources-cdn --no-wasm-dry-run
if ($LASTEXITCODE -ne 0) { throw 'Build Flutter gagal' }
Copy-Item .\demo\index.html .\build\demo\index.html -Force
```

Untuk melihat hasil lokal, jalankan `rtk python -m http.server 8765 --bind 127.0.0.1 --directory build/demo` dari folder mobile. Buka [demo lokal](http://127.0.0.1:8765/) dan hentikan server dengan Ctrl+C.

## 2. Publikasikan dari folder hasil build

Pilih akun atau tim Vercel yang sesuai untuk demo klien. Perintah produksi akan memublikasikan isi folder demo. Periksa folder saat ini sebelum menjalankannya.

```powershell
Set-Location C:\project\adika\mobile\build\demo
rtk npx.cmd vercel@latest login
rtk npx.cmd vercel@latest --prod
```

Saat pertama kali diminta, pilih tim yang benar, buat proyek baru bernama `adika-mobile-demo`, dan pilih direktori `./`. Gunakan preset **Other**, kosongkan Build Command, dan gunakan Output Directory `.`. Flutter sudah dikompilasi secara lokal. Folder ini berisi halaman pembungkus dan subfolder `app`.

## 3. Periksa tautan klien

Buka URL produksi dari terminal di jendela privat. Pastikan klien bisa mengaksesnya dengan pengaturan akses yang diinginkan. Untuk akses terbatas, gunakan pengaturan Deployment Protection tim. Akun contoh di layar dan tag noindex tidak membatasi akses.

- `/` membuka login dengan username dan kata sandi `demo`, lalu kode `123456`. Pilih PT pertama.
- `/?qr=demo` membuka laporan tanpa login.
- `/app/` membuka aplikasi langsung tanpa bingkai.

Untuk pembaruan, ulangi bagian 1 dan jalankan perintah produksi dari folder yang sama. Jika folder `.vercel` hilang setelah `flutter clean`, tautkan kembali ke proyek yang sudah ada.

Rujukan resmi [Vercel Deploy](https://vercel.com/docs/cli/deploy) dan [pengaturan build statis](https://vercel.com/docs/builds/configure-a-build).
