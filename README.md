
# Bank Sampah Klasik

## Mulai di sini untuk demo kelompok

**[Unduh satu paket untuk kelompok](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/archive/refs/heads/paket-demo-2026-12-23.zip)** · [Panduan bergambar 26 halaman](output/pdf/Panduan-Bank-Sampah-RW11.pdf) · [Hasil QA dan skenario uji](docs/QA-RW11.md) · [Log pengujian](docs/LOG-QA-RW11.txt)

| Kebutuhan | Berkas dan langkah pertama |
| --- | --- |
| Demonstrasi RT, RW, warga dan kas | [Unduh web latihan](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/paket-demo-2026-12-23/Web-Latihan-RW11.zip). Ekstrak ZIP, pasang Node.js beserta npm, buka **Mulai-Demo.cmd** di Windows dan tunggu sampai alamat muncul. |
| Mencoba di Android | [Unduh APK demo](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/paket-demo-2026-12-23/Bank-Sampah-Klasik-Demo.apk). Buka Bank Sampah Klasik Demo, lalu pilih Warga, Petugas timbang atau Bendahara. |
| Membagi peran presentasi | Halaman 5 memuat akun, halaman 6 memuat pembagian peran dan halaman 26 memuat naskah lima menit. [Lihat semua berkas dan SHA-256](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/tree/paket-demo-2026-12-23). |

Semua akun latihan tanpa kata sandi. Jalankan web dari laptop yang sama untuk memakai tautan di bawah. Urutan latihan dimulai dari [Siti](http://127.0.0.1:8211/bank-sampah/layanan/?akun=siti), [Petugas RT 01](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rt01), [Pengurus RW](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rw), lalu [Bendahara](http://127.0.0.1:8211/bank-sampah/layanan/?akun=bendahara). Coba juga [Rina](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rina), [RT 02](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rt02) dan [Log Perubahan S-001](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rw&menu=log&bukti=S-001).

**Gunakan data rekaan.** APK dan Flutter Web memakai data pilot tersendiri. Setoran Siti dan verifikasi RW hanya ada di modul web latihan. Paket ini belum terhubung ke akun atau kas warga.

## Modul layanan RW XI · 23 Desember 2026

[Kebutuhan, alur, kamus data, API dan panduan latihan](docs/LAYANAN-RW11.md) mengikuti notulensi 23 Desember. Untuk mencoba arsip, tabungan per orang, verifikasi RT ke RW, kas dan Excel, jalankan dari direktori proyek dengan Node.js dan npm.

```powershell
npm --prefix apps/portal ci --ignore-scripts
npm --prefix apps/portal start
```

Buka [modul latihan](http://127.0.0.1:8211/bank-sampah/layanan/) atau [portal lokal](http://127.0.0.1:8211/bank-sampah/). Pilih peran di kanan atas. Pengurus RW langsung melihat arsip 27 Oktober. Simulasi Siti dan transaksi Januari 2027 sudah dimuat di database latihan lokal `apps/portal/.latihan/rw11` dan bertahan setelah server dimulai ulang. Hanya gunakan data latihan. Di mesin baru, bangun portal dengan langkah Rust di bawah untuk memuat informasi publik pilot dan Flutter lama. Modul latihan sendiri tidak memerlukan build Flutter.

Jalankan `npm --prefix apps/portal test` untuk pengujian PostgreSQL lokal dan `npm --prefix apps/portal run test:web` untuk tes Edge termasuk unduhan Excel. Pengujian memakai database sementara yang terpisah. Untuk staging, siapkan skema dan akun dahulu, kemudian gunakan opsi `-WithLayanan` pada build portal dengan konfigurasi staging. Statistik membutuhkan opsi tambahan `-WithStatistics`. Jangan salin folder demo atau database lokal ke hosting.

## Pilot sebelumnya

Layanan warga, petugas timbang, dan bendahara Vila Bukit Tidar, RW XI Kelurahan Merjosari. [Blueprint](docs/BLUEPRINT.md) memuat aturan operasional dan kriteria penerimaan.

**[Cara hosting di situs RW](docs/HOSTING.md)** | [Rilis Google Play](docs/RILIS.md#google-play) | [Dokumentasi](docs/README.md)

## Struktur proyek

| Folder | Isi |
| --- | --- |
| `apps/bank_sampah/` | Aplikasi Android dan web, konfigurasi serta tes Flutter |
| `apps/portal/` | Portal publik RW dan tes browser |
| `crates/bank_sampah_core/` | Modul Rust untuk transaksi |
| `supabase/` | Migrasi, data simulasi dan pengujian database |
| `docs/` | Spesifikasi, desain, rencana, hosting dan panduan rilis |
| `scripts/` | Alat pengemasan hasil build |
| `rilis/` | Paket lokal per lingkungan, diabaikan Git |

Setelah build, jalankan `python scripts/paket.py demo` untuk mengumpulkan hasil di `rilis/demo/`. Gunakan `--web` jika hanya memerlukan ZIP situs.

## Android untuk warga dan petugas

Aplikasi utama berjalan di Android. Flutter dan Dart menangani layar, [Kotlin](apps/bank_sampah/android/app/src/main/kotlin/org/rw11merjosari/bank_sampah/MainActivity.kt) membuka aplikasi, dan [Rust](crates/bank_sampah_core/src/lib.rs) memeriksa berat, menghitung rupiah, serta menyiapkan CSV. Web memakai modul Rust yang sama melalui WebAssembly.

Siapkan Flutter 3.47.2, Rust stable dan Android NDK 28.2.13676358. Jalankan dari direktori repositori di PowerShell.

```powershell
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
.\apps\bank_sampah\build-rust.ps1 -Platform Android
Set-Location apps/bank_sampah
flutter pub get
flutter devices
flutter run --flavor demo -d <id-perangkat>
```

Untuk memasang tanpa komputer, buat APK dengan `flutter build apk --flavor demo --release`. Salin `build/app/outputs/flutter-apk/app-demo-release.apk` ke HP Android uji. Versi demo memiliki ID sendiri dan memakai kunci debug lokal. Semua data contoh kembali ke awal ketika proses aplikasi ditutup. [Langkah rilis Google Play](docs/RILIS.md#google-play)

## Web dan portal RW XI

Untuk mencoba jalur yang diusulkan bagi [situs RW XI](https://rw11merjosari.org/), jalankan dari direktori repositori.

```powershell
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.130 --locked
.\apps\portal\build.ps1 -WithApp
python -m http.server 8210 --bind 127.0.0.1 --directory apps/portal/target/rw/demo
```

Buka [portal lokal](http://127.0.0.1:8210/bank-sampah/) dan pilih **Buka aplikasi web**. Portal berisi informasi publik. Aplikasi web menyediakan akses sesuai peran. Paket ini belum mengubah situs resmi.

### Jalankan terpisah

**Flutter.** Gunakan Flutter 3.47.2 dari kanal stable. Dari direktori repositori, siapkan Rust dan bangun modul aplikasi. [Panduan rilis](docs/RILIS.md)

```powershell
rustup target add wasm32-unknown-unknown
.\apps\bank_sampah\build-rust.ps1
```

Jalankan perintah berikut dari `apps/bank_sampah`.

```powershell
flutter pub get
flutter run -d edge
```

Hasil simulasi tersedia ketika berganti peran dalam sesi aplikasi yang sama.

**Portal warga.** Siapkan toolchain Rust sesuai [panduan rilis](docs/RILIS.md), lalu jalankan dari direktori repositori.

```powershell
.\apps\portal\build.ps1
python -m http.server 8210 --bind 127.0.0.1 --directory apps/portal/dist
```

Buka `http://localhost:8210`. Portal demo menampilkan contoh jadwal, katalog, hasil kegiatan, dan berita dari modul Rust yang dikompilasi ke WebAssembly.

## Coba satu siklus

1. Pilih **Petugas timbang**. Cari `Ani`, pilih RT 10 dan nomor `KL-001`, lalu isi 2,5 kg kardus. Periksa dan simpan setoran.
2. Masuk sebagai **Warga** dari pemilih peran. Buka **Riwayat** dan pilih bukti terbaru.
3. Buka **Bendahara**, lalu **Stok material**. Catat penjualan dan pembayaran, atau buka tagihan contoh untuk mencoba pembayaran sebagian.
4. Buka **Laporan** untuk meninjau rekap periode dan mengunduh CSV. Penerbitan di simulasi muncul di ringkasan kolektif akun warga dalam aplikasi. Portal HTML demo memakai contoh data sendiri. Pada staging dan produksi, portal membaca laporan terbit dari Supabase yang sama.

## Dokumentasi

- [Indeks dokumentasi](docs/README.md)
- [Keputusan lapangan dan implementasi](docs/PERUBAHAN.md)
- [Setup, pengujian, dan rilis](docs/RILIS.md)
