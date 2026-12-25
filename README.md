
<img src="apps/portal/assets/brand.svg" width="84" alt="Logo Bank Sampah RW 11 Merjosari VBT">

# Bank Sampah Klasik

## Panduan penggunaan RW XI Merjosari

**Android 1.0.10** · [Panduan operasional](docs/PANDUAN-ANDROID-1.0.8.md) · [Hasil QA](docs/QA-Android-1.0.10.md) · [Cara memperbarui](docs/PEMBARUAN-ANDROID.md). Akses email dan buku RW sudah terhubung ke Supabase. Sebelas jenis material menunggu peninjauan bendahara. Login Google belum aktif.

**[Panduan bergambar 26 halaman](output/pdf/Panduan-Bank-Sampah-RW11.pdf)** · [Unduh paket lengkap](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/archive/refs/heads/paket-rw11.zip) · [Hasil QA](docs/QA-RW11.md) · [Log pengujian](docs/LOG-QA-RW11.txt)

| Kebutuhan | Berkas dan langkah pertama |
| --- | --- |
| Logo RW 11 Merjosari VBT | [Unduh logo PNG dan SVG](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/paket-rw11/Logo-Bank-Sampah-RW11.zip). Tersedia versi mendatar, ikon, foto profil, dan panduan warna. |
| Pencatatan setoran, tabungan dan kas | [Unduh web RW XI](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/paket-rw11/Web-RW11.zip). Ekstrak ZIP, pasang Node.js beserta npm, lalu buka **Mulai-Web.cmd** pada Windows. |
| Aplikasi Android | [Unduh APK 1.0.10](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/android-rw11/Bank-Sampah-RW11-1.0.10.apk). Pasang sekali di atas versi lama. Setelah itu, aplikasi memeriksa pembaruan saat dibuka. Tekan **Panduan peran** untuk melihat tugas warga, petugas timbang, dan bendahara. Jika email belum terkonfirmasi, isi alamat email di halaman **Masuk** dan pilih **Kirim ulang email konfirmasi**. [Panduan login dan status layanan](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/tree/android-rw11). |
| Pembagian tugas | Halaman 5 memuat hak akses, halaman 6 memuat alur setoran dan halaman 26 memuat lembar pemeriksaan akhir kegiatan. [Daftar berkas dan SHA-256](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/tree/paket-rw11). |

Setelah web berjalan, buka [portal](http://127.0.0.1:8211/bank-sampah/) atau [layanan RW](http://127.0.0.1:8211/bank-sampah/layanan/) di laptop yang sama. Tersedia akses lokal untuk [Siti](http://127.0.0.1:8211/bank-sampah/layanan/?akun=siti), [Rina](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rina), [RT 01](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rt01), [RT 02](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rt02), [Pengurus RW](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rw) dan [Bendahara](http://127.0.0.1:8211/bank-sampah/layanan/?akun=bendahara). Pengurus RW dapat menelusuri [Log Perubahan S-001](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rw&menu=log&bukti=S-001).

**Login Google.** Kode layanan RW, Flutter Web, dan Android mendukung Google melalui Supabase. Fitur ini memerlukan konfigurasi server dan pengaitan peran. APK lokal 1.0.1 yang diunduh dari paket tetap menggunakan pilihan peran. [Pengaturan akun dan hosting](docs/HOSTING.md#login-google-untuk-layanan-rw).

**Demo tanpa login.** Pilih **Buka Demo**. Gunakan **Salin kode demo** dan **Gabung dengan kode demo** jika ingin berbagi ruang antar-HP. Ketuk ikon muat ulang untuk melihat perubahan terbaru. [Panduan presentasi dan hasil QA](docs/QA-Android-1.0.10.md).

**Latihan pribadi.** Isi email dan kata sandi, lalu pilih **Masuk ke latihan Supabase**. Tiga peran berbagi satu ruang privat per akun. Perubahan dimuat ulang ketika memilih peran. Buku RW memerlukan profil yang telah diaktifkan pengurus.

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
