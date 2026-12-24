
# Setup dan rilis pilot

## Supabase

Gunakan proyek staging dan produksi terpisah. Biarkan skema `bank` di luar daftar **Exposed schemas**. API publik berada di `public` dan hak baca tiap peran diatur dalam migrasi. Periksa riwayat migrasi, lalu terapkan file yang belum ada dari folder `supabase/migrations` sesuai urutan nama. Di Supabase CLI lokal, `supabase start` dan `supabase db reset` membangun database sintetis. Jalankan `db reset` hanya pada Supabase lokal untuk pengembangan.

Untuk staging terkelola, jalankan `supabase db push` terhadap proyek staging yang sudah dipilih atau terapkan migrasi melalui proses rilis tim. Jalankan [seed sintetis](../supabase/seed.sql) di staging. Dari **Authentication → Users**, buat empat akun sintetis dengan kata sandi unik dan status email terkonfirmasi, lalu jalankan [pengaitan akun](../supabase/link-staging-accounts.sql). Ganti tanggal sesi melalui SQL editor jika sesi contoh sudah lewat. Di produksi, gunakan katalog, sesi, profil, dan stok awal yang disahkan pengurus. Matikan pendaftaran mandiri jika seluruh akun dibuat pengurus. Kunci klien menggunakan Supabase publishable key. [Dokumentasi Data API](https://supabase.com/docs/guides/api/securing-your-api)

## Build dashboard dan Android

Pasang Rust stable. Dari direktori repositori, siapkan target dan buat modul WebAssembly dasbor serta library tes Flutter.

```powershell
rustup target add wasm32-unknown-unknown
.\apps\bank_sampah\build-rust.ps1 -Platform Web,Host
```

Untuk APK, pasang Android NDK 28.2.13676358 lewat Android SDK Manager dan siapkan ketiga target arsitektur.

```powershell
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
.\apps\bank_sampah\build-rust.ps1 -Platform Android
```

Skrip memakai NDK dari Android SDK atau `ANDROID_NDK_HOME` bila disetel. Dasbor memuat `bank_sampah_core.wasm` dari folder web. APK memuat library Rust yang sesuai dengan arsitektur perangkat. Jalankan ulang build Rust setelah perubahan di `crates/bank_sampah_core`.

Salin `config/staging.example.json` menjadi `config/staging.json` dan isi URL serta publishable key proyek staging. Untuk produksi gunakan pasangan `production.example.json` dan `production.json`. Jalankan perintah dari `apps/bank_sampah`.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build web --release --no-web-resources-cdn --dart-define-from-file=config/staging.json
flutter build apk --debug --flavor demo
flutter build apk --release --flavor staging --dart-define-from-file=config/staging.json
```

Untuk APK rilis, isi salinan `android/key.properties.example` bernama `android/key.properties` dengan keystore milik penanggung jawab. Untuk produksi, gunakan `--flavor production` dengan konfigurasi produksi. Ketiga flavor memiliki ID pemasangan terpisah. [Dokumentasi Flutter Web](https://docs.flutter.dev/deployment/web) · [Dokumentasi Android](https://docs.flutter.dev/deployment/android)

## Google Play

ID aplikasi Android produksi adalah `org.rw11merjosari.bank_sampah`. Konfirmasikan ID dengan pemilik akun Play Console sebelum unggahan pertama. Versi demo memakai akhiran `.demo` dan kunci debug lokal, termasuk ketika dibuat dengan optimasi release. Gunakan APK demo untuk mencoba antarmuka. AAB demo hanya untuk memeriksa proses pengemasan.

1. Siapkan library Rust Android untuk ketiga arsitektur di atas. Uji akun staging dan alur transaksi di HP fisik sebelum memakai data warga.
2. Dari `apps/bank_sampah`, isi `config/production.json` dan `android/key.properties` sesuai contoh. Simpan keystore unggahan milik pengelola di luar repositori. Pastikan `APP_ENV` sama dengan flavor Android. Aplikasi akan menolak konfigurasi yang berbeda.
3. Naikkan nomor build di `pubspec.yaml` untuk setiap unggahan. Jalankan perintah berikut.

```powershell
flutter build appbundle --release --flavor production --dart-define-from-file=config/production.json
```

4. Unggah AAB dari `build/app/outputs/bundle/productionRelease/` ke pengujian internal di Play Console. Periksa target API, dukungan halaman 16 KB, login, dan pemasangan dari Google Play. Lengkapi informasi aplikasi, akses peninjau, kebijakan privasi, serta formulir keamanan data sesuai pemrosesan sebenarnya. Rilis publik mengikuti persetujuan pengurus dan proses peninjauan Google.

[Panduan Flutter Android](https://docs.flutter.dev/deployment/android) · [Target API Google Play](https://support.google.com/googleplay/android-developer/answer/11926878) · [Dukungan 16 KB](https://developer.android.com/guide/practices/page-sizes)

## Integrasi situs RW XI

Ikuti [panduan hosting](HOSTING.md) untuk membuat ZIP dan memasangnya melalui panel hosting.

Jalur usulan untuk menu **Bank Sampah** di situs RW adalah `https://rw11merjosari.org/bank-sampah/`. Folder `aplikasi/` memuat Flutter Web untuk warga, petugas dan bendahara. Portal dapat dibuka tanpa akun. Konfirmasikan jalur dan akses hosting dengan admin situs.

Siapkan Flutter, target Rust WebAssembly dan wasm-bindgen seperti di bawah. Dari direktori repositori, gunakan `.\apps\portal\build.ps1 -WithApp` untuk demo. Uji dengan `node apps/portal/test-browser.mjs --rw`. Untuk produksi, gunakan konfigurasi aplikasi dan portal yang menunjuk ke proyek Supabase produksi yang sama.

```powershell
.\apps\portal\build.ps1 -WithApp -Config apps/portal/config.production.json
```

Salin folder `apps/portal/target/rw/production/bank-sampah` ke akar hosting. Biarkan URL direktori berakhir dengan garis miring dan pastikan server memuat `index.html`, menyajikan `.wasm` sebagai `application/wasm`, dan mengecualikan folder ini dari pengalihan CMS. Terapkan header portal hanya pada portal dan header Flutter pada subfolder aplikasi. Di hosting yang tidak membaca `_headers`, atur header tersebut lewat server. Daftarkan URL aplikasi di pengaturan Auth dan uji login, muat ulang, serta akses bukti.

Jika skrip pihak ketiga di situs RW tidak dapat dipercaya untuk berbagi origin dengan aplikasi login, gunakan hosting terpisah seperti di bawah dan arahkan menu RW ke portal. Setelah versi produksi sudah dapat diunduh di Google Play, tambahkan `-PlayStorePublished` ke perintah build portal produksi untuk menampilkan tautan toko.

## Portal dan hosting terpisah

Pasang Rust stable dan CLI WebAssembly. Dari direktori repositori, siapkan alat build dan jalankan build demo.

```powershell
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.130 --locked
.\apps\portal\build.ps1
```

Untuk staging, salin `apps/portal/config.example.json` ke `apps/portal/config.staging.json`. Isi URL dan publishable key proyek Supabase yang sama dengan dashboard, lalu jalankan `.\apps\portal\build.ps1 -Config apps/portal/config.staging.json`. Untuk produksi, gunakan `config.production.json` dengan mode `production` dan konfigurasi proyek produksi.

Unggah isi `apps/portal/dist` untuk proyek Cloudflare Pages portal, dan isi `apps/bank_sampah/build/web` untuk proyek dashboard. Folder portal berisi HTML/CSS, artefak WebAssembly, penghubung browser hasil build, dan konfigurasi publik. Setel URL redirect Auth sesuai domain dashboard. Uji refresh dan buka bukti melalui `/?bukti=<uuid>` dengan dua akun warga berbeda. Halaman dashboard mengirim `noindex` melalui metadata dan header. [Domain Pages](https://developers.cloudflare.com/pages/configuration/custom-domains/) · [Routing Pages](https://developers.cloudflare.com/pages/configuration/serving-pages/)

## Uji lokal

`flutter test` memeriksa normalisasi kuantitas, navigasi peran pada lebar 360 px, dan alur dari pencarian anggota bernama sama sampai struk 2,5 kg muncul di akun warga. `node supabase/tests/run-local.mjs` menjalankan skenario akses, buku transaksi, dan publikasi pada PostgreSQL melalui PGlite. Instal `@electric-sql/pglite` atau atur `BANK_PGLITE_MODULE` dengan path modul. `node supabase/tests/concurrency.mjs` menjalankan U-05 menggunakan paket `pg` dan database PostgreSQL lokal kosong `bank_pilot_test`. Atur `BANK_TEST_DATABASE_URL` jika port berbeda.

`cargo test --locked --features bridge --manifest-path crates/bank_sampah_core/Cargo.toml` memeriksa validasi berat, perhitungan rupiah, dan keamanan format CSV. Sesudah build demo portal, `node apps/portal/test-browser.mjs` memakai `playwright-core` dan Edge untuk memeriksa muat WebAssembly, jadwal, pergantian periode laporan, dan percobaan ulang setelah API gagal. Tambahkan `--dashboard` sesudah build web Flutter untuk memeriksa pemuatan pustaka Rust dan alur bendahara.

| Skenario | Pemeriksaan lokal 1 Desember 2026 |
|---|---|
| U-01 dan U-02 | Uji SQL lulus untuk akses bukti milik sendiri, penolakan antarwarga, dan pengulangan kunci permintaan. |
| U-03 dan U-04 | Uji SQL lulus untuk stok setelah penjualan, pembayaran sebagian, pelunasan, dan pemisahan periode penerimaan WIB. |
| U-05 | Dua koneksi PostgreSQL berebut stok 2 kg. Koneksi kedua menunggu penguncian. Satu penjualan tersimpan, koneksi kedua ditolak, dan stok akhir nol. |
| U-06 | Uji SQL lulus untuk catatan sebelum koreksi, perubahan stok, penolakan pratinjau kedaluwarsa, dan penerbitan revisi. |
| U-07 | Edge menampilkan portal pada 360, 768, dan 1440 px tanpa geser horizontal. Uji peran anonim memastikan tabel anggota dan fungsi bukti bersifat privat. |
| U-08 dan U-09 | Uji Flutter dan SQL lulus untuk desimal, riwayat, serta pemilihan dua anggota bernama sama. |

Pada 1 Desember 2026, analyzer Flutter selesai tanpa temuan dan tiga tes Flutter lulus. Build web release membuka Ringkasan dan Stok material di Edge. APK debug demo berhasil dibangun, tetapi emulator Pixel 6 berhenti saat boot.

Pada 19 Desember 2026, APK demo release dipasang dan dijalankan di emulator Android 15 x86-64. Pengujian mencakup akses warga, jadwal dan riwayat. Empat tes Flutter mencakup layar 320 dan 360 piksel, warna teks, serta pengulangan penyimpanan setoran. Uji browser tambahan menjalankan aplikasi melalui jalur `/bank-sampah/aplikasi/`. Pengujian HP fisik, akun Supabase terkelola, dan distribusi internal Google Play masih diperlukan.

Uji lokal memakai data sintetis dan identitas peran uji. Verifikasi Supabase Auth dan Data API terkelola, kunjungan dari WhatsApp, serta proses lapangan dicatat saat staging tersedia.

## Pemeriksaan pilot

Catat waktu muat portal dan waktu konfirmasi setoran pada jaringan depo, alur pengguna di perangkat sebenarnya, serta selisih terhadap stok fisik dan bukti pembayaran. Siapkan penanggung jawab akun dan cadangan. Uji pemulihan pada proyek terpisah sebelum memasukkan data nyata. Keputusan domain, pemasangan menu RW, dan distribusi APK mengikuti D-05. [Cadangan Supabase](https://supabase.com/docs/guides/platform/backups)
