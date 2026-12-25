# Android 1.0.9 · Latihan Supabase

**25 Desember 2026** · [Panduan Android](PANDUAN-ANDROID-1.0.8.md) · [Pemeriksaan layanan inti](QA-Android-1.0.8.md)

## Cara memeriksa saat presentasi

1. Isi email terverifikasi dan kata sandi di layar masuk, lalu pilih **Masuk ke latihan Supabase**. Bila sudah masuk, buka **Latihan**. Pastikan judul **Latihan • Supabase** dan tanda **Simulasi** terlihat sebelum mengisi apa pun.
2. Sebagai Bendahara, simpan jadwal berstatus **Terjadwal** dan harga satu material. Gunakan informasi fiktif.
3. Pilih **Keluar** di dalam latihan. Masuk sebagai Petugas timbang. Catat setoran perorangan untuk anggota **KL-001** dengan material tadi. Simpan nomor bukti.
4. Kembali sebagai Bendahara dan periksa nomor tersebut di **Buku setoran**. Masuk sebagai Warga dan periksa bukti di **Riwayat** serta jadwal terbit. Perubahan dibaca saat memilih peran. Pergantian akun email membuka ruang berbeda.
5. Setelah selesai, pilih **Keluar** dari peran latihan. Pada **Pilih peran**, tekan **Atur ulang latihan**. **Batal** mempertahankan isi. **Ya, atur ulang** mengganti perubahan ketiga peran dengan data awal hanya untuk akun ini. Data contoh bawaan akan terlihat lagi.

Tombol kembali di bagian atas membawa pengguna ke akun asli. Hindari mengisi transaksi presentasi di sana. Jangan gunakan data pribadi warga di ruang latihan. Ekspor dan bukti yang sudah dikirim ke luar aplikasi tidak ikut berubah saat diatur ulang.

## Hasil verifikasi

- Flutter lulus 36 tes, termasuk alur masuk dari formulir, ketiga peran, perubahan harga, penyimpanan bukti, tinjauan warga, pembatalan dan konfirmasi pengaturan ulang. Pemeriksaan statis bersih.
- Tes SDK Supabase menggunakan HTTP tiruan untuk memeriksa pembatasan pemilik, penolakan revisi lama, kegagalan jaringan dan dua perangkat yang membuka latihan pertama kali.
- Pengujian langsung di PostgreSQL Supabase dengan peran terautentikasi memeriksa pembuatan, pembacaan, pembaruan, penolakan revisi lama dan penggantian isi latihan. Transaksi dibatalkan setelah uji. Setoran dan jadwal RW tetap kosong selama pengujian.
- Tabel latihan memakai RLS dan membatasi isi ke pemilik akun. Akses anonim ditolak. Tidak ada pemicu yang menyalin data latihan ke transaksi operasional. Tidak ada penambahan hak hapus database.
- Pengujian tidak memakai sandi pengguna dan tidak membuktikan proses masuk pada HP tertentu. Buka ulang latihan jika perangkat lain mengubah data. Koneksi internet diperlukan untuk membuka peran dan menyimpan perubahan.
