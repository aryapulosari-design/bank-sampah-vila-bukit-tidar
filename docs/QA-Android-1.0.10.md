# Demo bersama · Bank Sampah Klasik 1.0.10

[Unduh APK Android](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/android-rw11/Bank-Sampah-RW11-1.0.10.apk) · [Panduan penggunaan](PANDUAN-ANDROID-1.0.8.md)

## Peserta mencoba sendiri

Di layar masuk, tekan **Buka Demo** tanpa mengisi email atau kata sandi. Jika masih masuk ke akun pribadi, keluar dahulu. Pastikan judul **Demo • Supabase** terlihat. Pilih Warga, Petugas timbang atau Bendahara. Gunakan **Keluar** dari peran untuk kembali ke pilihan peran. Tombol kembali di kiri atas menutup demo.

Setiap instalasi mempunyai ruang sendiri di Supabase. Coba beberapa peran pada HP yang sama untuk melihat satu rangkaian transaksi. Gunakan koneksi internet dan data fiktif. Jangan membagikan akun atau kode verifikasi email.

## Satu kelompok mencoba dari beberapa HP

1. **HP bendahara** membuka **Buka Demo → Salin kode demo** pada halaman pemilihan peran. Kirim kode secara pribadi kepada anggota kelompok.
2. **HP petugas dan warga** memilih **Gabung dengan kode demo** di layar masuk. Tempel kode lengkap lalu ketuk **Gabung**. Tidak perlu registrasi.
3. **Bendahara** mengatur harga Kardus di Katalog material, lalu membuat jadwal dengan status Terjadwal. Tunggu konfirmasi penyimpanan.
4. **Petugas timbang** memilih Setoran. Ketuk ikon muat ulang di kanan atas jika halaman sudah terbuka. Pilih anggota KL-001, periksa harga Kardus, masukkan berat dan simpan. Bacakan nomor bukti.
5. **Bendahara** membuka Buku setoran lalu mengetuk **Muat ulang demo** di sebelah judul Demo • Supabase. Cocokkan nomor bukti dan nilai.
6. **Warga** mengetuk **Muat ulang demo** lalu membuka Riwayat dan Jadwal. Setoran atas nama anggota lain atau setoran kolektif tidak muncul di riwayat pribadi.

Untuk melihat perubahan, gunakan ikon muat ulang di sebelah judul demo atau masuk ulang ke peran. Jika dua orang menyimpan bersamaan, aplikasi menolak revisi yang sudah lama. Muat ulang dan periksa nomor bukti sebelum mengulang. Untuk sesi ramai, gunakan satu ruang per kelompok. Jika menutup ruang teman, gunakan kode yang sama untuk bergabung lagi.

## Setelah presentasi

Pilih **Keluar** dari peran, lalu **Atur ulang latihan → Ya, atur ulang**. Tindakan ini mengembalikan contoh awal untuk semua peserta yang menggunakan kode tersebut. Akun pribadi dan buku RW terpisah. Kode tetap berlaku setelah pengaturan ulang. Siapa pun yang memiliki kode dapat membaca, mengubah dan mengatur ulang ruang itu, jadi jangan memajangnya secara publik.

Ruang tamu berlaku 24 jam setelah penyimpanan terakhir. Data kedaluwarsa tidak bisa dibaca dan dibersihkan saat ruang baru dibuat. Batas server adalah 256 ruang aktif, masing-masing hingga 256 KiB. Ini batas penyimpanan, bukan hasil uji beban 256 HP. Latihan pribadi dengan email tetap tersedia melalui **Masuk ke latihan Supabase**.

## Hasil pemeriksaan 25 Desember 2026

- 37 tes Flutter lokal lulus, termasuk tampilan HP 360 piksel, masuk tanpa email, validasi kode, pergantian peran, muat ulang, pembatalan dan pengaturan ulang.
- Satu tes integrasi dijalankan terpisah dengan dua klien SDK tanpa sesi login ke Supabase RW XI. Harga, nomor bukti, riwayat warga dan pengaturan ulang cocok di kedua klien. Ruang uji dikembalikan ke data awal.
- Pemeriksaan PostgreSQL lokal dan transaksi Supabase yang dibatalkan mencakup isolasi antarkode, penolakan revisi kedaluwarsa, format dan batas ukuran. Akses baca langsung ke tabel tamu dan latihan pribadi ditolak untuk pengunjung.
- Pengujian ini belum mencakup banyak HP fisik secara bersamaan. Ruang bersama menggunakan penyegaran manual. Panduan ini khusus kegiatan presentasi.
