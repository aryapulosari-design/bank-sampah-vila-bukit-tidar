# Panduan operasional Android 1.0.10
**Bank Sampah Klasik · RW XI Merjosari**
Untuk bendahara, petugas timbang dan warga · 25 Desember 2026

[Unduh panduan tiga halaman untuk kelompok](../output/pdf/Panduan-Operasional-Android-1.0.8.pdf)

## Mulai dari HP

1. Pasang [APK 1.0.10](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/android-rw11/Bank-Sampah-RW11-1.0.10.apk) di atas versi lama dan pilih **Perbarui**. Mulai versi 1.0.7, gunakan **Cek pembaruan**. Tutup layar latihan lama sebelum memperbarui.
2. Buka aplikasi. Jika masih berada di **Akun Anda**, ketuk **Periksa akses**. Jika diminta masuk, gunakan email terkonfirmasi dan kata sandi sendiri. Google belum diaktifkan. Jangan bagikan sandi, OTP, atau tautan verifikasi.
3. Untuk akun baru, daftar dan buka tautan verifikasi terbaru di email. Setelah kembali ke aplikasi, masuk sekali lagi bila perlu. Verifikasi email membuktikan kepemilikan akun. Pengurus masih perlu mencocokkan identitas dan memberikan peran.
4. Periksa nama dan peran sebelum bekerja. **Simulasi** menandai ruang latihan. Kembali ke akun asli sebelum mencatat kegiatan RW.

## Siapa melakukan apa?

| Peran | Tugas utama | Batas akses |
|---|---|---|
| Bendahara | Kelola material, harga setor, jadwal dan berita. Periksa buku, stok, koreksi, penjualan, pembayaran dan laporan. | Tidak bisa memberi peran pada diri sendiri atau membuat identitas petugas lewat APK. |
| Petugas timbang | Pilih sesi, cocokkan penyetor, lihat harga, timbang dan simpan bukti. Ajukan koreksi bila keliru. | Hanya sesi yang ditugaskan. Harga ditetapkan bendahara. |
| Warga | Lihat jadwal, lalu cocokkan nomor bukti, material dan berat pada Riwayat. | Hanya bukti perorangan yang terhubung ke nomor anggotanya. Setoran kolektif masuk atas nama RT. |
| Pengelola akses | Cocokkan akun dengan keputusan pengurus, nomor anggota, RT dan penugasan sesi melalui pengelola database. | Tidak perlu membuat akun admin bersama. Simpan akses teknis di luar APK. |

## Sebelum penimbangan pertama

1. **Bendahara → Katalog material**. Ada 11 nama dari rekap 27 Oktober 2026. Buka satu jenis, periksa nama, satuan dan presisi, lalu nyalakan **Terima material ini**. Pastikan kembali ejaan *Botol / Bodong*. Ulangi untuk jenis yang memang diterima.
2. Tekan **Atur harga** untuk setiap jenis aktif. Ketik rupiah per satuan tanpa titik. Periksa kembali sebelum menyimpan. Harga tidak diambil otomatis dari rekap lama. Jika belum diisi, bukti tetap bisa mencatat berat tetapi nilainya ditandai belum lengkap.
3. **Bendahara → Jadwal & berita → Tambah jadwal**. Masukkan lokasi dan, bila ada, nama atau nomor kontak resmi yang boleh dilihat warga. Ketuk tanggal dan jam **WIB** untuk mengatur waktu. Gunakan **Draf** sampai siap, kemudian ubah ke **Terjadwal** dan simpan. Periksa di Jadwal warga. Jika berubah, perbarui jadwal yang sama.
4. Pengelola akses perlu menyiapkan daftar RT dan anggota terverifikasi, akun petugas, sesi operasional beserta waktu mulai dan berakhir, lalu penugasan petugas ke sesi itu. Pengumuman jadwal saja tidak memberi hak mencatat setoran. Masuk ulang setelah penugasan berubah.

## Dari timbangan sampai laporan

1. Petugas membuka **Setoran** dan memilih sesi aktif. Gunakan nomor anggota untuk membedakan nama yang sama. Pilih RT untuk setoran kolektif.
2. Pilih material dan periksa harga. Masukkan berat bersih sesuai satuan. Tekan **Periksa setoran**, cocokkan dengan penyetor lalu **Simpan setoran**. Tunggu nomor bukti. Jika respons terputus, gunakan **Coba lagi** agar permintaan yang sama diperiksa.
3. Bendahara membuka **Buku setoran**, memilih periode yang sama dan membuka nomor bukti. Jika daftar sudah terbuka sebelum transaksi, ketuk ikon **Perbarui buku setoran**. Cocokkan asal, petugas, berat, harga saat timbang, nilai dan stok. Perubahan harga berikutnya berlaku pada bukti baru.
4. Jika ada salah timbang, petugas membuka bukti di **Buku sesi**, mengajukan perubahan beserta alasan, lalu bendahara memeriksa **Koreksi**. Jangan membuat setoran kedua untuk menutup kesalahan.
5. **Penjualan** mencatat harga jual ke pengepul saat barang diserahkan. Catat pembayaran hanya setelah uang diterima. Periksa sisa tagihan dan stok, lalu tinjau **Laporan** sebelum diterbitkan. Nilai acuan setoran tidak otomatis menjadi penerimaan kas atau saldo tabungan.

## Presentasi dari satu atau beberapa HP

Pilih **Buka Demo** tanpa mengisi email. Setiap HP mempunyai ruang sendiri. Untuk berbagi, pilih **Salin kode demo** di layar pilihan peran. Peserta lain memilih **Gabung dengan kode demo** pada layar masuk, lalu menempelkan kode. Perangkat yang bergabung tetap memiliki ruang sendiri saat memilih **Buka Demo** lagi. [Lihat langkah presentasi dan batas akses](QA-Android-1.0.10.md).

## Latihan pribadi dengan email

Pada layar masuk, isi email dan kata sandi lalu pilih **Masuk ke latihan Supabase**. Jika sudah masuk, buka **☰ → Latihan** sebagai bendahara. Pada peran lain cari ikon topi pendidikan atau gunakan **Coba dengan akun latihan** jika peran belum aktif. Pastikan bagian atas bertuliskan **Latihan • Supabase**. Gunakan data fiktif. Pilih Bendahara untuk mengatur harga, tekan **Keluar** di dalam latihan, pilih Petugas timbang untuk menyimpan setoran, lalu kembali ke Bendahara dan cocokkan nomor bukti. Gunakan tombol kembali di bagian atas untuk kembali ke buku asli.

Perubahan latihan tersimpan per akun setelah penyimpanan berhasil. Untuk melihat perubahan di perangkat kedua, buka ulang latihan memakai akun yang sama. Setiap orang memakai akun sendiri. Semua peran memerlukan koneksi internet saat dibuka. Setiap kali memilih peran, aplikasi memuat perubahan terakhir dari Supabase. Data dari sesi lokal lama yang sudah ditutup tidak bisa dipulihkan. Jika jaringan terputus atau latihan berubah di perangkat lain, buka ulang latihan sebelum mencoba lagi.

### Membersihkan latihan setelah presentasi

1. Pastikan tulisan **Latihan • Supabase** masih terlihat. Tekan **Keluar** dari peran latihan agar kembali ke **Pilih peran**.
2. Ketuk **Atur ulang latihan** di bawah pilihan peran. Pilih **Batal** untuk mempertahankan perubahan, atau **Ya, atur ulang** untuk mengembalikan ketiga peran ke data awal.
3. Tunggu pesan **Latihan kembali ke data awal**. Buka ulang latihan pada perangkat lain. Jika muncul konflik, muat ulang sebelum memutuskan apakah perubahan terbaru juga boleh dihapus.

Pengaturan ulang mengganti isi ruang latihan milik akun tersebut. Contoh bawaan tetap muncul. Akun login, data latihan akun lain dan buku RW tetap utuh. Berkas atau bukti yang sudah dibagikan di luar aplikasi tidak ikut terhapus. Gunakan nama dan transaksi fiktif selama presentasi.

## Jika ada masalah

| Gejala | Pemeriksaan |
|---|---|
| Masih diminta konfirmasi | Gunakan email yang sama dan tautan terbaru. Periksa spam. Jangan mendaftar ulang. |
| Peran belum aktif | Minta pengurus mencocokkan identitas, lalu ketuk **Periksa akses**. |
| Daftar material kosong | Bendahara perlu mengaktifkan jenis yang diterima. |
| Tidak ada sesi timbang | Periksa tanggal, jam WIB dan penugasan petugas. Jadwal publik terpisah dari sesi. |
| Bukti tidak ditemukan | Cocokkan nomor, periode, peran, akun serta penanda Simulasi. Pastikan petugas sudah mendapat nomor bukti. |
| Layanan gagal dibuka | Catat versi, menu, jam kejadian dan pesan. Kirim tangkapan layar yang menutupi data pribadi kepada pengelola. |
