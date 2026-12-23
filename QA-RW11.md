# Hasil QA Bank Sampah Klasik RW XI

**23 Desember 2026 · layak untuk simulasi kelompok dengan data contoh.** Uji warga sungguhan masih memerlukan akun aktif, server bersama dan rekonsiliasi oleh pengurus.

[Buka panduan 26 halaman](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/blob/main/output/pdf/Panduan-Bank-Sampah-RW11.pdf) · [Paket demo](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/tree/paket-demo-2026-12-23) · [Catatan hasil uji](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/blob/main/docs/LOG-QA-RW11.txt)

## Hasil yang bisa diperagakan

Gunakan satu laptop. Setelah mengekstrak ZIP web dan memasang Node.js beserta npm, buka **Mulai-Demo.cmd** di Windows. Tunggu alamat tampil. Buka [layanan lokal](http://127.0.0.1:8211/bank-sampah/layanan/). Untuk memulai dengan data contoh awal, hentikan server dan ekstrak ZIP asli ke folder baru.

| Tahap | Yang harus terlihat pada buku latihan baru |
| --- | --- |
| Warga Siti, N-001 | Saldo Rp20.500, menunggu Rp0, bukti S-001. |
| Petugas RT 01 | Botol PET 2,5 kg × Rp3.000 dan kardus 3 kg × Rp1.500. Bukti baru S-005 senilai Rp12.000 dikirim dalam KRM-3. |
| Siti sebelum pengesahan | Tersedia Rp20.500 dan menunggu Rp12.000. |
| RW memeriksa kedua berat | Bukti berstatus Disahkan. Saldo Siti Rp32.500 dan menunggu Rp0. |
| Bendahara menjual 1 kg PET Rp4.000 | Setelah penerimaan Rp2.500, tagihan tersisa Rp1.500 dan kas Rp125.500. |
| Bendahara mencatat penarikan Rp10.000 | Kas Rp115.500, saldo Siti Rp22.500. |
| Pengurus membuka Log Perubahan | Cari nomor yang muncul. Jejak S-005 dari uji terpisah ada di berkas log. [S-001](http://127.0.0.1:8211/bank-sampah/layanan/?akun=rw&menu=log&bukti=S-001) sudah ada di buku baru. |

Akun latihan tanpa kata sandi. Pada web tersedia Pengurus RW, Petugas RT 01, Petugas RT 02, Warga Siti, Warga Rina dan Bendahara. APK dan Flutter Web merupakan pilot terpisah untuk Ani Rahma, Dimas Pratama dan Nanda Putri. Simulasi ini tidak tersinkron dengan buku Siti. Jangan memakai data asli atau melakukan transfer uang.

## Hasil per lingkungan

| Lingkungan | Hasil teramati |
| --- | --- |
| Layanan RW XI pada PGlite | 8 tes lulus. Duplikat, tarif terkunci, aduan, pengembalian, perubahan RT, koreksi, batas bulan, tabungan, kas, stok dan drop box. |
| Penerimaan SQL pilot | Lulus. Visibilitas bukti, pengulangan permintaan, pembayaran WIB, koreksi, privasi portal dan nama mirip. |
| PostgreSQL lokal, dua transaksi bersamaan | Satu dari dua penjualan 2 kg berhasil dari stok 2 kg. Dari dua penarikan Rp15.000 dengan saldo Rp20.000, satu ditolak PT409. Saldo Rp5.000, kas Rp85.000, tepat satu penarikan. Server pengujian dimatikan setelah tes. |
| Microsoft Edge, layanan | Lulus pada lebar 320, 360, 768 dan 1440 piksel. Akses enam peran latihan, pencarian, pemulihan koneksi, bukti, pembukuan, pencarian log dan penyembunyian saldo ketika sesi habis. |
| Arsip 27 Oktober 2026 | 11 baris menghasilkan 675 kg dan Rp1.637.400, selisih Rp0. Isi Excel dibaca kembali. Ekspor RT 01 dan 7 lembar bulanan lulus. Nama “Botol / Bodong” masih memerlukan konfirmasi. |
| Portal dan Flutter Web | Lulus pada Edge. Portal 360, 768 dan 1440 piksel, jadwal, pemulihan respons gagal, stok, validasi pembayaran dan CSV. Pengujian tambahan dari ZIP membuka arsip, enam akun, menu tambahan, filter log dan formulir petugas Flutter. |
| Flutter | 6 tes lulus, analisis tanpa temuan. Meliputi formulir akun tiruan, keluar, saldo tertunda, koma desimal, simpan ulang dengan kunci sama, riwayat dan navigasi layar kecil. |
| Rust | Dua tes inti dan satu tes portal lulus. Rupiah, presisi, CSV berisi kutip dan angka negatif. Modul native dan WebAssembly yang telah dibangun dipakai untuk demo. |
| Android | APK demo 1.0.0 dengan tanda tangan debug v2 dan zipalign 16 KB lulus. Berisi arm64-v8a, armeabi-v7a dan x86_64. Instalasi, akses tiga peran, riwayat, buku sesi, stok, keluar dan kembali ke pemilih peran dicoba pada emulator Android 17 x86_64, halaman memori 16 KB, 720 × 1600. |

## Hal yang diperbaiki dan yang belum teruji

- Nomor bukti, pelaku dan transisi status sekarang terbaca dari daftar log. Pencarian mencakup 500 entri terbaru. Periksa rincian sebelum dan sesudah dengan mengeklik baris.
- Pesan akun lama dibersihkan saat berpindah akun. Respons sesi web kedaluwarsa mengembalikan layar masuk. Formulir email dan sandi diuji dengan respons tiruan. Akun, pemulihan sandi, dan perizinan Supabase yang benar-benar aktif belum diuji di server bersama.
- Emulator awal tidak stabil saat memulai Android. Uji yang lulus menggunakan emulator QA terpisah dengan grafis perangkat lunak. Pemeriksaan transaksi lengkap dilakukan di web dan tes otomatis. Belum ada uji lapangan di HP fisik, jaringan beberapa RT, atau rekening nyata.
- Beberapa dependensi turunan npm mengeluarkan peringatan usang saat instalasi. Instalasi dan uji fungsi tetap lulus. Tinjau dependensi sebelum peluncuran publik.
- Konfirmasi ejaan arsip, saldo pembukaan, alur otorisasi, pencairan dan prosedur cadangan bersama RW. Aktifkan satu alur input sebelum operasional. Tidak ada situs atau basis data produksi yang diubah.

## Mengulang pengujian

Jalankan dari akar repositori. Gunakan lingkungan lokal dan data contoh. Untuk menyiapkan portal Rust, Flutter Web, pustaka Rust native dan emulator, ikuti [panduan rilis](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/blob/main/docs/RILIS.md). Pengujian portal pilot membutuhkan hasil build demo di apps/portal/target/rw/demo/bank-sampah.

```powershell
npm --prefix apps/portal ci --ignore-scripts --include=dev
npm --prefix apps/portal test
npm --prefix apps/portal run test:web
npm --prefix apps/portal run test:portal
$env:BANK_PGLITE_MODULE=(Resolve-Path 'apps/portal/node_modules/@electric-sql/pglite/dist/index.js').Path
node supabase/tests/run-local.mjs
cargo test --locked --features bridge --manifest-path crates/bank_sampah_core/Cargo.toml
cargo test --locked --manifest-path apps/portal/Cargo.toml
Set-Location apps/bank_sampah
flutter test --no-pub --reporter expanded
flutter analyze --no-pub
flutter build apk --flavor demo --release --no-pub
```

Untuk tes dua koneksi, siapkan PostgreSQL lokal kosong di 127.0.0.1 port 55497 dengan basis data khusus bernama `bank_pilot_test`. Atur `BANK_PG_MODULE` ke lokasi modul Node `pg/lib/index.js` bila tidak terpasang di repositori. Jalankan `node supabase/tests/concurrency.mjs` dari akar. Skrip membuat skema dan data uji, lalu memeriksa kunci dan saldo. Gunakan basis data kosong baru pada setiap pengulangan.

Jalankan `python scripts/demo_kelompok.py` setelah build demo portal serta Flutter Web untuk menghasilkan ulang ZIP web. Skrip mengemas daftar berkas demo dan migrasi secara eksplisit. Basis data latihan yang sudah dipakai dan folder dependensi tidak disertakan.
