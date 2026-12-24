# Hosting Bank Sampah Klasik di situs RW XI

Target pemasangan adalah `https://rw11merjosari.org/bank-sampah/`. Tombol **Buka aplikasi web** menuju `/bank-sampah/aplikasi/`. Kedua halaman memakai berkas statis. Server hanya perlu melayani HTTPS dan WebAssembly. Flutter dan Rust digunakan di komputer pembuat paket.

## 1. Pilih paket

- **Uji tampilan** menggunakan `rilis/demo/web/bank-sampah-demo.zip`. Data contoh terpisah dari transaksi warga. Gunakan komputer lokal atau hosting uji.
- **Layanan warga** menggunakan `rilis/production/web/bank-sampah-production.zip` setelah akun, hak akses, dan data awal disahkan pengurus.

Jika admin sudah menerima ZIP yang sesuai, langsung ke langkah 3. APK dan AAB digunakan untuk Android dan tidak perlu diunggah ke folder web.

## 2. Buat ZIP dari repositori

Siapkan Flutter, Rust dan wasm-bindgen sesuai [panduan rilis](RILIS.md), serta Python 3. Jalankan PowerShell dari akar repositori. Untuk demo, gunakan perintah berikut.

```powershell
.\apps\portal\build.ps1 -WithApp
python scripts/paket.py demo --web
python -m http.server 8210 --bind 127.0.0.1 --directory apps/portal/target/rw/demo
```

Buka [portal lokal](http://127.0.0.1:8210/bank-sampah/). Hentikan server dengan Ctrl+C.

Untuk produksi, ikuti [setup Supabase](RILIS.md#supabase). Buat salinan berkas berikut jika belum tersedia. Pertahankan konfigurasi yang sudah diisi.

| Contoh | Salinan lokal | Nilai yang perlu diisi |
| --- | --- | --- |
| `apps/portal/config.example.json` | `apps/portal/config.production.json` | `mode` menjadi `production`, URL dan publishable key |
| `apps/bank_sampah/config/production.example.json` | `apps/bank_sampah/config/production.json` | URL dan publishable key yang sama, `APP_ENV` bernilai `production`, URL portal sesuai target |

Semua konfigurasi klien dapat dibaca pengguna. Jangan masukkan kata sandi database, kunci rahasia, atau `service_role`. Daftarkan URL aplikasi HTTPS pada pengaturan redirect Supabase Auth.

```powershell
.\apps\portal\build.ps1 -WithApp -Config apps/portal/config.production.json
python scripts/paket.py production --web
```

Lanjutkan ke pengemasan hanya jika build berhasil. Setelah aplikasi Android terbit, tambahkan `-PlayStorePublished` pada perintah build lalu buat ZIP ulang.

## 3. Pasang melalui panel hosting

Panduan ini memakai contoh cPanel. Jika akses hanya melalui editor WordPress, serahkan ZIP ke admin hosting. Jangan mengunggah paket sebagai plugin atau media. Jika situs utama memuat skrip yang tidak dipercaya untuk mengakses sesi login, gunakan [hosting terpisah](RILIS.md#portal-dan-hosting-terpisah).

1. Di **Domains**, cari `rw11merjosari.org` dan catat **Document Root**. Gunakan `public_html` hanya jika memang tercantum untuk domain ini.
2. Di [File Manager](https://docs.cpanel.net/cpanel/files/file-manager/), unggah ZIP ke folder sementara di luar direktori publik lalu pilih **Extract**. Pastikan ada satu folder `bank-sampah` yang berisi `index.html`, `config.json`, `assets/` dan `aplikasi/index.html`.
3. Cadangkan folder `bank-sampah` lama di luar direktori publik jika ada. Salin folder baru ke Document Root. Pastikan hasilnya `<Document Root>/bank-sampah/index.html`. Biarkan halaman utama, konfigurasi CMS dan folder lain tetap utuh.
4. Pastikan server membuka `index.html` secara otomatis dan mengirim `.wasm` dengan tipe `application/wasm`. Jika CMS menampilkan 404, minta admin mengecualikan jalur `/bank-sampah/` dari pengalihan. Terapkan aturan keamanan portal dan aplikasi secara terpisah sesuai [panduan integrasi](RILIS.md#integrasi-situs-rw-xi).
5. Buka portal dari HP, pilih **Buka aplikasi web**, lalu muat ulang. Pastikan jadwal muncul dan warga hanya melihat bukti miliknya. Untuk produksi, pastikan pilihan peran simulasi tidak muncul. Setelah lolos, tambahkan menu **Bank Sampah** di situs RW dengan tujuan `/bank-sampah/`.

## 4. Jika ada masalah

Jika halaman kosong, periksa akses ke `/bank-sampah/portal_bg.wasm` dan `/bank-sampah/aplikasi/bank_sampah_core.wasm`. Keduanya harus mengembalikan HTTP 200 dengan isi WebAssembly. Jika tampilan lama masih muncul, bersihkan cache untuk jalur tersebut.

Jika rilis gagal, nonaktifkan menu sementara dan kembalikan folder cadangan. Pemulihan berkas web tidak mengembalikan transaksi database. Jika data terpengaruh, hentikan input dan ikuti [prosedur rilis](RILIS.md).

## Login Google untuk layanan RW

Login Google tersedia pada halaman layanan RW di web setelah Supabase dihubungkan. APK lokal 1.0.1 dan Flutter Web lokal memakai pilihan peran. Pengelola tidak perlu membagikan kata sandi bersama. Satu akun Google tidak otomatis mendapat peran atau akses tabungan.

1. Gunakan proyek Supabase khusus Bank Sampah. Ikuti [panduan pengaturan server](RILIS.md#supabase) dan hubungkan pengguna yang diizinkan dengan peran RW. Periksa izin akses sebelum memasukkan data warga.
2. Di [Google Auth Platform](https://console.cloud.google.com/auth/clients), buat klien jenis **Web application**. Daftarkan origin HTTPS layanan. Salin alamat callback dari [provider Google di Supabase](https://supabase.com/dashboard/project/_/auth/providers?provider=Google) ke daftar redirect Google. Biasanya alamat ini berbentuk `https://PROJECT_REF.supabase.co/auth/v1/callback`.
3. Simpan Client ID dan Client Secret di pengaturan provider Google Supabase. Jangan memasukkan Client Secret, kata sandi basis data atau kunci server ke GitHub, APK atau konfigurasi web. Di **URL Configuration**, izinkan alamat lengkap halaman layanan, misalnya `https://HOST/bank-sampah/layanan/`, termasuk garis miring terakhir.
4. Pada salinan konfigurasi portal untuk staging, setel `"googleLogin": true` setelah provider siap. Isi URL dan kunci publik proyek yang sama. Dari akar repositori, jalankan `.\apps\portal\build.ps1 -WithApp -WithLayanan -Config apps/portal/config.staging.json`. Jangan mengunggah berkas konfigurasi sumber atau folder server lokal.
5. Buka halaman layanan dan pilih **Masuk dengan Google**. Selesaikan di tab yang sama. Setelah Google mengembalikan pengguna, layanan meminta hak akses dari server lewat `baca_rw`. Uji akun warga, pengurus, dan satu akun tanpa penugasan. Akun terakhir tidak boleh melihat pembukuan. Periksa juga pembatalan, keluar, dan login ulang sebelum mengaktifkan untuk warga.

Jika tombol tidak muncul, periksa konfigurasi hasil build dan lingkungan layanan. Bila akses ditolak setelah memilih akun Google, minta pengelola memeriksa penugasan akun. Jangan menyerahkan kata sandi, kode masuk, atau tautan pengembalian ke grup.

Rujukan pengelola tersedia di [Supabase Google Auth](https://supabase.com/docs/guides/auth/social-sign-in/auth-google) dan [alur PKCE](https://supabase.com/docs/guides/auth/sessions/pkce-flow).

### Masuk melalui Android dan Flutter Web

Flutter memakai alur OAuth Supabase di browser serta PKCE. Saat halaman kembali ke aplikasi, server memeriksa peran dengan `konteks_akun`. Pemberian akses di layanan RW dan profil Flutter harus diperiksa masing-masing. Pilihan peran hanya ada dalam paket lokal.

1. Sesudah Google aktif di Supabase, isi salinan konfigurasi Flutter untuk lingkungan yang sesuai. Setel `GOOGLE_LOGIN` ke `true`. URL dan publishable key harus cocok dengan proyek pada layanan RW.
2. Di daftar redirect Supabase, izinkan alamat sesuai lingkungan. Untuk Android staging gunakan `id.merjosari.rw11.staging://login-callback/`. Untuk produksi gunakan `id.merjosari.rw11.production://login-callback/`. Untuk Flutter Web daftarkan alamat lengkap halaman aplikasi, misalnya `https://HOST/bank-sampah/aplikasi/`. Jangan gunakan wildcard untuk domain publik.
3. Buat build sesuai [panduan rilis](RILIS.md). Pengaktifan di dashboard tidak mengubah APK lokal yang telah beredar. Di Android, buka aplikasi dari kondisi tertutup, lanjutkan ke Google di browser dan periksa bahwa halaman kembali ke aplikasi yang benar.
4. Uji login saat aplikasi masih terbuka dan sesudah ditutup. Akun tanpa penugasan harus tetap berada di halaman masuk. Sesudah keluar, pastikan riwayat pengguna sebelumnya tidak muncul. Pengujian Flutter lokal menggunakan respons tiruan dan tidak menggantikan pemeriksaan di ponsel dengan akun resmi.

Panduan teknis menggunakan [referensi Flutter Supabase](https://supabase.com/docs/reference/dart/auth-signinwithoauth).

## Portal statis di Vercel

Untuk menampilkan portal tanpa buku transaksi RW, gunakan folder baru berisi `vercel.json` dari `apps/portal` dan subfolder `bank-sampah/` dari hasil build portal statis. Pastikan isi folder hanya berkas publik. Jangan sertakan folder kerja, arsip warga, folder layanan lokal, file SQL, konfigurasi rahasia atau kunci penandatanganan. URL akar akan menuju `/bank-sampah/`. Aplikasi Flutter Web ada di `/bank-sampah/aplikasi/`. Paket statis lokal tidak menyediakan login Google atau penyimpanan bersama.
