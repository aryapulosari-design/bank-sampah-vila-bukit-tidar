# Pemeriksaan APK 1.0.5 dan data RW XI

**24 Desember 2026 · untuk uji internal.** Pengurus belum dapat mengandalkan server ini untuk menyimpan saldo atau transaksi warga. [Buka rekap dan penilaian tiga halaman](../output/pdf/Rekap-dan-Kesiapan-RW11.pdf).

## Cara melihat data dari foto

1. Pasang pembaruan Android. Jika akun sudah masuk dan layar **Akun Anda** tampil, gulir ke bawah tombol **Keluar**. Tidak perlu keluar atau mendaftar ulang.
2. Buka **11 jenis sampah RW 11**. Nama dan satuan juga muncul di **Jadwal** untuk warga dan **Katalog material** untuk bendahara. Pada layar pemilihan peran, daftar berada di bawah tombol peran.
3. Cocokkan dengan halaman pertama PDF. Semua sebelas perkalian cocok dengan lembar 27 Oktober 2026, total 675 kg dan Rp1.637.400. Tanda bintang pada Botol / Bodong menandai ejaan yang masih perlu diperiksa.
4. Bedakan katalog acuan dari harga yang disahkan. Daftar latihan Android mempunyai 15 pilihan karena mempertahankan empat jenis tambahan. Web lokal memuat 11 nama dari arsip dan mempertahankan pilihan sebelumnya. Pengurus perlu menetapkan harga sesuai tanggal transaksi.

## Hasil pemeriksaan

| Bagian | Hasil | Cakupan |
| --- | --- | --- |
| Flutter | 27 tes lulus | Formulir, sesi, akses, katalog, jadwal, stok dan riwayat. Dua kegagalan awal pada layar kecil diperbaiki dengan memindahkan daftar ke bawah tombol peran. Uji 320 dan 360 piksel lulus kembali. |
| SDK Supabase | Termasuk dalam tes Flutter | Respons terkontrol untuk pendaftaran, kirim ulang, alamat kembali Android, PKCE, tujuh kondisi gagal dan kerahasiaan pesan. Saat Google belum aktif, tombol masuk diganti petunjuk email dan pemeriksaan ulang. |
| Microsoft Playwright di Edge | Lulus lokal | Portal 360–1440 piksel, layanan 320–1440 piksel, enam akun uji, 11 pilihan tanpa duplikasi, tarif kosong, cetak, ekspor Excel, koreksi, putus koneksi, kas, pembayaran sebagian, saldo dan jejak bukti. Login Google memakai respons terkontrol. |
| PostgreSQL lokal | Lulus | Dua kali impor menghasilkan 11 jenis tanpa setoran. Data Kardus yang sudah ada tetap sama. Hak akses, pencegahan pencatatan ganda, koreksi dan privasi diuji. Akses anonim dan akun tanpa peran ditolak. |
| Portal dan Rust | Lulus lokal | 8 tes portal dan 3 tes Rust. |
| Supabase bersama | Belum siap | Email aktif, konfirmasi wajib, Google nonaktif. Keempat tampilan publik dan fungsi konteks_akun mengembalikan HTTP 404. Login email berhasil pada satu akun yang dikonfirmasi pengguna. Pendaftaran warga baru belum terbukti hingga masuk ke layanan RW di HP. |

## Pemeriksaan APK terpasang

Emulator Android RW11QA menjalankan versi 1.0.5 (kode 6). Layar masuk dan pendaftaran terbuka. Formulir kosong menampilkan permintaan alamat email. Pemeriksaan Google sempat gagal terhubung, lalu **Cek lagi** menampilkan status nonaktif sesuai Supabase. Tidak ada akun yang dibuat atau email yang dikirim selama pengujian ini.

Pada layar pemilihan peran, pemeriksa membuka **11 jenis sampah RW 11** dan menggulir sampai Mainan. Sebelas nama yang dibaca dari layar Android cocok dengan arsip. Hasil tersebut membuktikan tampilan daftar bawaan. Pengambilan katalog bersama dari server masih menunggu pemasangan layanan data.

<img src="Katalog-Android-1.0.5.png" alt="Sebelas jenis sampah dari Duplek hingga Mainan di Android" width="360">

Paket berukuran 63.108.204 byte. Pemeriksaan Android SDK mengonfirmasi tanda tangan APK v2 dan sertifikat yang sama dengan 1.0.4. Tiga berkas kode aplikasi cocok dengan hasil kompilasi akhir untuk arm64-v8a, armeabi-v7a, dan x86_64.

SHA-256 APK 1.0.5

    16A12861EB8B9C0F7B8552A540BCC1F49292E030D4EC339B76F3312C0A6E7B31

## Syarat sebelum membuka layanan

- Pasang dan periksa skema data di proyek RW yang dituju. [Impor nama](../supabase/imports/20261027_material_rw11.sql) bersifat terpisah dan belum dijalankan di server. Nama baru masuk dalam keadaan nonaktif. Konfirmasikan nama, satuan dan tarif sebelum mengaktifkannya. Impor ini tidak memindahkan harga, uang, transaksi, atau hak akses.
- Tentukan siapa yang dapat melihat, membuat, mengesahkan, mengoreksi, membatalkan, dan mengekspor data tiap RT. Tiga menu APK saat ini masih menunggu keputusan pengurus. Periksa bahwa pemilik akun hanya dapat melihat bukti yang diizinkan.
- Siapkan [pengiriman email warga](https://supabase.com/docs/guides/auth/auth-smtp), uji daftar, konfirmasi, kirim ulang, masuk, keluar, dan pemulihan akun di dua HP. Aktifkan [Google](https://supabase.com/docs/guides/auth/social-login/auth-google) bila dipilih dan uji pembatalan serta tautan kembali.
- Cocokkan saldo, stok, dan kas awal dengan buku pengurus. Jalankan transaksi dari timbang hingga pengesahan, koreksi, penjualan dan pelunasan. Ulangi pengiriman saat internet terputus, periksa log, lalu buktikan cadangan bisa dipulihkan.
- Cocokkan SOP jam buka, jadwal, pengumpulan, dan pencatatan jenis serta volume dengan [Permen LHK 14/2021 Pasal 12 ayat (3) dan Lampiran III](https://jdih.menlhk.go.id/kiosk/files/2021pmlhk014_menlhk_07162021153127.pdf#page=10). Penilaian ini tidak mengesahkan tata kelola atau fasilitas fisik RW. Perlu pemeriksaan lanjutan terhadap penyimpanan sesi, jaringan dan privasi menurut [OWASP MASVS](https://mas.owasp.org/MASVS/).
