# Hasil QA Android 1.0.8 · RW XI Merjosari

25 Desember 2026 · [Panduan operasional](PANDUAN-ANDROID-1.0.8.md) · [Unduh APK](https://github.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/raw/refs/heads/android-rw11/Bank-Sampah-RW11-1.0.8.apk)

## Ringkasan

Akses email dan layanan inti tersedia. Pengujian di Supabase memakai peran Bendahara di dalam transaksi database. Perangkat pengguna dan login dengan kata sandi pribadi tidak digunakan dalam pengujian. Data latihan tersimpan di ruang terpisah per akun terautentikasi. Pengguna tanpa sesi hanya memperoleh latihan lokal.

| Pemeriksaan | Hasil | Bukti yang diperiksa |
|---|---|---|
| API publik | Lulus | HTTP 200 untuk material dan jadwal. HTTP 401 tanpa login untuk profil, harga internal dan ruang latihan. |
| Profil dan buku RW | Lulus | Profil aktif mengembalikan peran Bendahara. Ketujuh bagian buku, stok dan pratinjau laporan berhasil dibaca. |
| Jadwal di server | Lulus | Satu draf terbaca secara internal dan nol di jadwal warga. Setelah rollback, nol jadwal uji tertinggal. |
| Penyimpanan latihan | Lulus | Insert dan update dalam transaksi yang dibatalkan. RLS membatasi pemilik. Uji SDK dengan HTTP tiruan memeriksa GET, POST, PATCH, buka ulang dan konflik revisi. |
| Akses database | Lulus | RLS aktif pada seluruh 17 tabel di skema bank dan tabel latihan. Akses lintas akun latihan diuji di PostgreSQL lokal. |
| Katalog | Perlu peninjauan | 11 nama dari rekap Oktober, tanpa mengubah transaksi, saldo, atau harga kini. Semua menunggu aktivasi. |
| Flutter | Lulus | 32 tes. Termasuk dialog latihan 360 × 800, salah isi kontak dengan jam, pindah peran, harga saat timbang, koneksi putus dan bukti tanpa duplikasi. |
| Analisis Flutter | Lulus | Tidak ditemukan masalah pada pemeriksaan akhir. |
| Pembaruan Android | Lulus | 7 pengujian mode produksi mencakup pemeriksaan versi, pembatalan, izin instalasi, paket berbeda, checksum dan gangguan koneksi. |
| PostgreSQL lokal | Lulus | Impor dua kali, pembatasan harga, penolakan harga kedaluwarsa, bukti lama setelah perubahan harga, draf, koreksi stok, penjualan dan pembayaran. |
| Login Google | Belum aktif | Penyedia Google belum diaktifkan di server. Gunakan email terverifikasi. |

## Masalah yang diperbaiki

- Akun terverifikasi sebelumnya belum memiliki skema layanan dan profil operasional. Endpoint inti yang semula mengembalikan 404 kini tersedia.
- Dialog latihan sebelumnya dapat memakai koneksi utama. Dialog sekarang mengikuti ruang tempat formulir dibuka. Bukti yang dibagikan dari latihan diberi penanda.
- Nama parameter halaman bertabrakan dengan waktu jadwal. Nama variabel profil juga bertabrakan dengan alias penjualan. Keduanya diperbaiki dan seluruh menu buku diuji.
- Bendahara mengatur harga acuan. Petugas dapat melihatnya. Setiap baris bukti menyimpan harga saat timbang dan perhitungan dibulatkan per baris ke rupiah terdekat. Harga yang belum diisi tidak dianggap nol.

## Batas kesiapan

- Belum ada data RT, anggota, penugasan petugas atau sesi riil pada saat pemeriksaan. Sebelum operasional, lengkapi dan cocokkan data tersebut serta harga material dengan pengurus.
- Modul tambahan untuk arsip, jurnal tabungan per nasabah serta persetujuan RT/RW tidak dipasang di server. APK ini memakai layanan inti. Nilai setoran tidak mengkredit saldo tabungan.
- Pemeriksaan Supabase menandai perlindungan kata sandi bocor belum aktif. Tinjau pengaturan Auth sebelum membuka pendaftaran luas.
- Ruang latihan dibatasi 1 MiB per akun. Gunakan identitas fiktif. Bila ada konflik antarperangkat, buka ulang latihan untuk membaca revisi terbaru.
- Uji terakhir di HP perlu memeriksa pembaruan dari versi sebelumnya, masuk dengan akun pribadi, latihan lintas peran dan konfirmasi hasil setelah aplikasi dibuka kembali.

## Catatan untuk pengelola teknis

Migrasi aktif dipasang melalui MCP dalam urutan `skema_pilot`, `layanan_pilot`, `harga_dan_latihan`, `buku_jadwal`, `buku_bendahara`. Nomor versi yang dibuat server berbeda dari nama berkas lokal. Cocokkan riwayat migrasi sebelum penerapan berikutnya. Hindari menjalankan semua berkas sekaligus di proyek aktif karena `layanan_rw11` mencakup fitur keuangan tambahan. Data uji dan seed lokal tidak dimasukkan ke produksi.
