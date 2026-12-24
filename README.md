# Bank Sampah Klasik RW 11 · Android 1.0.4

[Unduh APK 1.0.4](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/android-rw11/Bank-Sampah-RW11-1.0.4.apk) · [Periksa SHA-256](SHA256SUMS.txt)

Jika versi 1.0.2 atau 1.0.3 sudah terpasang, pilih **Perbarui**. Buka **Bank Sampah Klasik** dengan ikon rumah hijau dan botol putih. Berkas di GitHub memerlukan akses ke repositori.

## Sudah mendaftar?

1. Isi email dan kata sandi yang dipakai saat daftar, lalu pilih **Masuk**.
2. Jika diminta verifikasi, periksa alamat email di formulir. Pilih **Kirim ulang email konfirmasi** satu kali.
3. Buka email terbaru di HP yang sama. Cek juga folder spam. Hindari membuka tautan lama atau membagikannya.
4. Tekan tautan konfirmasi. Jika Android menawarkan pilihan aplikasi, pilih **Bank Sampah Klasik**. Bila perlu, kembali ke aplikasi lalu pilih **Masuk** dengan kata sandi semula.

## Baru pertama kali menggunakan aplikasi?

Pilih **Belum punya akun? Daftar**, isi email aktif dan kata sandi minimal delapan karakter, ulangi kata sandi, lalu pilih **Buat akun**. Buka email konfirmasi di HP yang sama dan lanjutkan seperti langkah 4.

| Yang muncul | Langkah berikutnya |
| --- | --- |
| Berhasil masuk, akses RW belum aktif | Login berhasil. Jangan daftar lagi. Minta pengurus mencocokkan akun dengan keanggotaan dan pilih **Periksa akses**. |
| Tautan lama membuka localhost | Kembali ke aplikasi, coba masuk. Jika masih diminta verifikasi, minta tautan baru dari APK 1.0.4. |
| Tidak menerima email atau terlalu banyak permintaan | Cek folder spam dan alamat tujuan. Tunggu sebelum mencoba lagi. Pengurus perlu memastikan layanan email sudah mendukung alamat warga. |
| Layanan pemeriksaan peran RW belum tersedia | Pengurus perlu memeriksa pemasangan database. Mendaftar ulang tidak akan memperbaikinya. |

## Status pengujian · 24 Desember 2026

Alamat kembali aplikasi Android telah disimpan dan diverifikasi di Supabase. Login Google belum aktif. Pengirim email bawaan Supabase terbatas untuk anggota tim proyek. [Panduan SMTP Supabase](https://supabase.com/docs/guides/auth/auth-smtp).

Enam belas tes otomatis lulus, termasuk alur email belum terkonfirmasi, kirim ulang, profil berbeda, peran belum tersedia, dan keluar. Pengujian SDK menggunakan respons terkontrol. Keberhasilan setiap akun tetap perlu dikonfirmasi di perangkat pemilik.

Untuk mencoba menu saat akses RW belum tersedia, pilih **Coba dengan akun latihan**, lalu pilih **Warga**, **Petugas timbang**, atau **Bendahara**. Data latihan tersimpan sementara dan terpisah dari data RW.

[Kode sumber versi ini](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/commit/e077dd6)
