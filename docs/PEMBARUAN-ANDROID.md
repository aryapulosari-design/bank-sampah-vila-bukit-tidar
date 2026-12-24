# Pembaruan Bank Sampah Klasik di Android

## Untuk pengguna

Pasang satu kali APK terbaru dari [halaman unduhan resmi](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/tree/android-rw11). Jika aplikasi sudah ada di HP, pilih **Perbarui**. Jangan hapus aplikasi lama. Tidak perlu menghubungkan HP ke laptop atau masuk ke GitHub.

Pada pembukaan berikutnya, aplikasi memeriksa versi di GitHub. Ketika kembali dari latar belakang, aplikasi memeriksa lagi setelah enam jam sejak pemeriksaan yang berhasil. Pemeriksaan tidak mengirim email, nomor anggota, saldo, atau kata sandi ke GitHub.

1. Jika ada versi baru, simpan pekerjaan yang belum selesai. Pilih **Nanti** jika masih mencatat setoran.
2. Pilih **Perbarui** untuk mengunduh APK. Selama proses ini, biarkan aplikasi terbuka. Gunakan Wi-Fi jika kuota terbatas.
3. Bila Android meminta izin, periksa bahwa aplikasi sumber adalah **Bank Sampah Klasik**. Izinkan pemasangan dari sumber ini, lalu kembali. Android meminta konfirmasi terakhir untuk memperbarui aplikasi. Izin dapat dimatikan kembali setelah selesai.
4. Buka ulang aplikasi dan pilih **Cek pembaruan** untuk memeriksa versi. Tombol tersedia di layar masuk, layar **Akun Anda**, menu **Akun** warga dan petugas, serta bagian bawah menu navigasi bendahara.

Jika koneksi gagal, aplikasi tetap dapat dibuka. Tekan **Cek pembaruan** untuk mencoba lagi. Jika pemeriksaan atau pemasangan gagal, gunakan **Buka unduhan**. Bila Android menyatakan paket tidak cocok, jangan hapus aplikasi atau memaksa pemasangan. Hubungi pengurus.

Pembaruan APK tidak mengubah peran akun, harga, saldo atau transaksi di server. Untuk memahami tugas masing-masing pengguna, buka **Panduan peran**.

## Bukti pengujian 24 Desember 2026

Pembaruan dari 1.0.6 (versi uji) ke 1.0.7 (kode 8) berhasil pada emulator Android RW11QA. Aplikasi menawarkan versi baru sebelum login, mengunduhnya dari repositori publik dan memeriksa paket. Setelah izin dan persetujuan diberikan di emulator, Android memasang versi 1.0.7. Pemeriksaan manual kemudian menyatakan versinya sudah terbaru. Pengujian ini tidak menggunakan HP warga.

| Tawaran otomatis | Konfirmasi Android | Versi terbaru |
| --- | --- | --- |
| <img src="android-107/prompt2.png" width="220" alt="Tawaran pembaruan otomatis"> | <img src="android-107/confirm107.png" width="220" alt="Android meminta konfirmasi"> | <img src="android-107/upToDate107.png" width="220" alt="Versi 1.0.7 sudah terbaru"> |

[Panduan peran pada layar HP](android-107/roles107.png) menjelaskan urutan kerja dan cara mengajukan koreksi. Pengurus masih perlu menyepakati pembagian wewenang akhir.

Paket publik berhasil diunduh tanpa kredensial GitHub. Ukurannya 63.272.804 byte dan tanda tangan APK v2 valid. SHA-256 hasil unduhan sama dengan berkas lokal dan metadata rilis.

    f894dd1ddf0b741c0814fc828d898b5a71876292ba453ccc1712a189751513d4

Seluruh 30 tes Flutter lulus. Ketujuh tes pada berkas pengujian pembaruan juga lulus dengan konfigurasi produksi. Sebagian tes tercakup di kedua rangkaian. Analisis kode aplikasi dan pengujian tidak menemukan masalah.

## Untuk pengelola rilis

Gunakan paket produksi dengan nama aplikasi dan sertifikat lama. Naikkan versi dan kode di `apps/bank_sampah/pubspec.yaml`. Jalankan pengujian Flutter biasa dan pengujian khusus Android dari folder aplikasi.

```powershell
flutter test --no-pub
flutter test --no-pub --dart-define=APP_ENV=production test/updates_test.dart
flutter analyze --no-pub
flutter build apk --flavor production --release --no-pub --dart-define-from-file=config/production.json
```

Dari akar proyek, jalankan `./scripts/prepare-android-update.ps1` setelah menyiapkan worktree cabang `android-rw11` di `rilis/Android-RW11`. Skrip memeriksa nama paket, nama versi, kode, sertifikat dan checksum. Perbarui tautan README, lalu terbitkan APK, `latest.json` dan `SHA256SUMS.txt` dalam satu commit pada cabang tersebut. Biarkan APK versi sebelumnya tersedia selama cache GitHub diperbarui. Verifikasi unduhan tanpa login dan cocokkan SHA-256.

Aplikasi hanya mengambil APK dari jalur tetap di GitHub proyek. Aplikasi memeriksa SHA-256, nama paket, versi, kode yang lebih tinggi, dan kecocokan sertifikat sebelum memanggil pemasang Android. Jangan memasukkan kunci penandatanganan, kata sandi, token atau data pribadi ke berkas rilis publik.
