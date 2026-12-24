# Layanan RW XI Merjosari · rancangan uji 23 Desember 2026

## Tujuan dan batas

Satu entri timbangan harus cukup untuk bukti pribadi, serah terima, tabungan, stok dan rekap. Pilot 1 Desember memakai Flutter, Supabase Auth, fungsi PostgreSQL, Rust dan portal HTML. Pilot mencatat stok langsung dan belum menetapkan hak tabungan pribadi. Alur berikut menjadi jalur uji terpisah dengan pemeriksaan RW. Pertahankan riwayat pilot. Jangan mengoperasikan dua jalur input untuk kegiatan yang sama.

Berdasarkan transkripsi di notulensi dan prompt, 27 Oktober 2026 adalah tanggal satu lembar. Sebelas perkalian menghasilkan 675 kg dan Rp1.637.400, cocok dengan nilai tertulis. Nomor RW11-20261027-01 hanya kunci internal. Tidak ada bukti jumlah orang, jumlah setoran, RT, periode penuh, tanggal jual atau tanggal bayar. Foto sudah dibandingkan dengan sebelas baris arsip. Ejaan “Botol / Bodong” pada baris keempat masih perlu konfirmasi pengurus. Kolom yang belum diketahui tetap kosong. Arsip tidak pernah menghasilkan mutasi.

**Keputusan RW sebelum penggunaan nyata**

Konfirmasi ejaan “Botol / Bodong”, arti harga dan cakupan lembar, arti drop box, jadwal dan pengecualian tiap RT, wewenang menimbang, mengesahkan, mengoreksi, mengubah harga dan membayar, pembulatan per baris, waktu pembukuan, bukti pencairan, prosedur pindah atau keluar, angka yang boleh terbit dan cakupan statistik. Seluruh contoh Januari 2027 adalah latihan. Asumsi sementara memakai titik fisik, verifikasi RW, rupiah bulat terdekat per baris (setengah naik) dan WIB.

## Prioritas dan kriteria penerimaan

1. **P0** Pengurus dapat mencocokkan satu lembar, mengimpor setelah pratinjau, mendeteksi duplikat dan perbedaan, mencetak serta mengunduh angka yang sama. Pisahkan hitungan, ejaan, dan persetujuan.
2. **P0** RT dapat mencatat beberapa jenis dalam satu bukti dengan harga terkunci, mengirim sekali, dan menindaklanjuti selisih. RW hanya mengesahkan berat cocok. Warga dapat memeriksa bukti dan melapor.
3. **P0** Bendahara mencocokkan stok, kas dan hak warga. Pembayaran parsial, pengulangan permintaan dan saldo kurang wajib aman. Rekap harus menjelaskan perbedaan bulan setor dan bulan buku.
4. **P1** Perubahan anggota, jadwal, tarif, pengecualian, drop box, jejak audit, pelatihan dan statistik. **Syarat rilis** adalah rekonsiliasi buku lama, uji antarperangkat, persetujuan RW serta pembatasan API lama saat peralihan.

## Matriks laporan dan input

|Laporan dan pembaca|Masukan dan waktu|Penyaring, angka dan penelusuran|
|---|---|---|
|Rekap per Jenis · RW|Identitas lembar, tanggal rekap, label asli, nama baku, kg, harga, nilai tertulis dan total sumber|Pilih arsip dan status. Selisih = tertulis − hasil. Berhenti pada baris sumber. Bandingkan bukti terkait tanpa menambahkannya.|
|Setoran terverifikasi · RW, RT sendiri|Nomor, ID nasabah, RT saat setor, tanggal setor dan sah, harga pada bukti, gram|Bulan, RT, jenis. Kelompokkan jenis dan tarif. Jumlahkan subtotal yang sudah dibulatkan. Buka nomor asal.|
|Saldo Saya · pemilik|Saldo awal yang disepakati, pengesahan, penyesuaian tertaut dan penarikan dibayar|Tanggal buku dan bukti. Saldo = awal + sah ± koreksi − dibayar. Tertunda ditampilkan terpisah.|
|Serah terima · RT dan RW|Pilih bukti, tanggal kirim, penerima, timbang RW per jenis, alasan dan timbang ulang|Kiriman, RT dan status. Diterima − dikirim. Dilarang membagi selisih otomatis.|
|Penjualan dan kas · bendahara, RW|Pembeli, tanggal jual, kg, harga jual, tanggal dan referensi pembayaran, biaya, sumber, penerima, petugas|Tagihan = jual − diterima. Kas = awal + penerimaan aktual − biaya − penarikan. Tampilkan saldo berjalan dan bukti.|
|Bulanan · RW|Bukti sah, mutasi tabungan, kas dan stok, berat tanpa label|Periode WIB. Hitung ID dan bukti unik dari data dasar. Stok = awal + masuk − keluar ± koreksi. Tertunda dihitung pada batas akhir periode.|
|Drop box · RT dan RW|Kode titik, lokasi, RT, waktu, petugas, kantong, gram, jenis, pemilik opsional, bukti|Bedakan barang belum dikenal, ditautkan dan sah. Barang sah hanya dihitung di stok RW.|
|Log dan statistik · RW|Waktu, pelaku, alasan, objek, sebelum/sesudah. Sesi dan tampilan halaman layanan|Bandingkan periode dan halaman. Estimasi peramban unik tidak mewakili jumlah penyetor. Statistik seluruh situs perlu integrasi admin RW.|

## Alur dan rancangan layar

- **Warga** melihat saldo tersedia paling atas, tertunda dan jadwal, lalu mutasi → rincian bukti → Laporkan Kesalahan. Nomor terbawa otomatis.
- **Petugas RT** mencari nama atau ID → isi tanggal dan sumber → tambah jenis → periksa kg dan rupiah → simpan → centang bukti → kirim. Jika selisih, lihat catatan RW dan periksa bukti yang tepat.
- **RW** melihat kiriman masuk → isi berat aktual → catat perbedaan dan alasan → timbang ulang atau kembalikan bukti → sahkan sekali. Pilih rekap untuk memeriksa baris dan mencetak.
- **Bendahara** memilih stok dan pembeli → catat jual → catat penerimaan sebagian atau lunas. Untuk pencairan, periksa identitas, saldo dan kas → bayar di luar sistem → catat bukti sukses. Jangan konfirmasi jika transfer gagal.

Pada ponsel, pemilih peran latihan dan judul berada di atas, menu dapat digulir, angka utama diikuti kelompok berat × harga per jenis. Di desktop menu tetap di kiri, penyaring di atas tabel, angka rata kanan, total di bawah. Cetakan menyembunyikan navigasi dan tindakan. Koneksi gagal harus mempertahankan formulir dan kunci permintaan. Tampilkan alasan jika harga berubah, bukti sudah terkirim, kas tidak cukup atau periode ditutup.

## Pemindahan buku lama

1. Tentukan tanggal potong, buat cadangan dan daftar nomor anggota tetap. Cocokkan orang bernama sama memakai nomor dan RT bersama petugas. Pisahkan akun tugas dari rekening pribadi.
2. Masukkan lembar historis di pratinjau arsip. Cocokkan tiap baris dan catat persetujuan. Jangan membuat rekening dari baris material. Tautkan bila bukti individu ditemukan.
3. Rekonsiliasi saldo awal per orang, kas, stok per jenis, piutang dan bukti tertunda bersama dua pemeriksa. Gunakan referensi buku lama. Catat selisih sebelum menyalin saldo awal sebagai mutasi pembukaan.
4. Uji satu RT paralel dengan buku kertas. Cocokkan saldo dan unduhan setiap akhir kegiatan. Hentikan input ganda saat beralih, uji pemulihan cadangan lalu perluas setelah persetujuan. Bila gagal, hentikan penulisan, simpan log dan kembali ke buku yang disepakati.

## Model data dan API

```mermaid
erDiagram
  AUTH_USERS ||--o| PROFIL : masuk
  PROFIL ||--o| TUGAS_RT : wilayah
  RT ||--o{ TUGAS_RT : membatasi
  ANGGOTA ||--o| PROFIL : pemilik
  ANGGOTA ||--|{ KEANGGOTAAN : riwayat
  RT ||--o{ KEANGGOTAAN : domisili
  RT ||--o{ JADWAL_RT : lokasi
  JADWAL ||--o| JADWAL_RT : kegiatan
  MATERIAL ||--o{ TARIF : berlaku
  ANGGOTA ||--o{ TITIPAN : menyetor
  KANTONG o|--o| TITIPAN : ditimbang
  KIRIMAN o|--o{ TITIPAN : diperiksa
  TITIPAN ||--o| SETORAN : disahkan
  SETORAN ||--|{ DETAIL_SETORAN : berisi
  MATERIAL ||--o{ DETAIL_SETORAN : jenis
  SETORAN ||--o{ MUTASI_STOK : masuk
  TITIPAN ||--o{ ADUAN : dilaporkan
  TITIPAN o|--o{ JURNAL : kredit_atau_koreksi
  ANGGOTA o|--o{ JURNAL : tabungan_dan_penarikan
  ARSIP ||--o{ NAMA_ARSIP : label_baku
  ARSIP ||--o{ TAUTAN_ARSIP : mencocokkan
  TITIPAN ||--o| TAUTAN_ARSIP : asal
  PENJUALAN ||--|{ DETAIL_JUAL : harga_jual
  PENJUALAN ||--o{ MUTASI_STOK : keluar
  PENJUALAN ||--o{ PEMBAYARAN : diterima
  PEMBAYARAN }o--|| BUKU_RW : penerimaan
  JURNAL }o--|| BUKU_RW : mutasi
  PROFIL ||--o{ JEJAK : mencatat
  PROFIL ||--o{ PERMINTAAN : idempotensi
```

### Kamus kolom penting

Kolom wajib kecuali yang bertanda ?. Nama mengikuti skema privat `bank`. Kode bisnis berupa teks. UUID berasal dari database atau identitas Supabase. Tanggal adalah tanggal kalender WIB, waktu pencatatan memakai `timestamptz`. Nama dan nomor bukti selalu diperlakukan sebagai teks.

|Entitas|Kolom, tipe dan sumber|Validasi, relasi dan kegunaan|
|---|---|---|
|profil, tugas_rt|akun_id UUID dari Auth, nama dan peran teks, aktif boolean, anggota_id UUID?, wilayah UUID|Hanya profil aktif. Warga terkait satu anggota. RT harus punya penugasan ke rt.id. Gunakan akun kerja terpisah untuk pengurus yang juga menabung.|
|anggota, keanggotaan|id UUID, nomor unik, nama, anggota UUID, mulai date, wilayah UUID, status dan alasan teks dari RW|Riwayat efektif per anggota. Akhir diturunkan dari awal berikutnya dikurangi satu hari. Aktivitas dihitung dari bukti, tidak mengubah status.|
|material, tarif|jenis UUID, mulai date, harga integer, umum boolean dari RW|Kunci jenis dan tanggal. Pilih versi terakhir yang sudah berlaku. Hanya versi yang diizinkan tampil ke publik. Harga jual berasal dari detail_jual.|
|jadwal, jadwal_rt|id UUID, mulai timestamptz, lokasi, status, rt, penanggung, catatan? teks|Tugas dan pengecualian jadwal dipisahkan dari tanggal setor. Publik hanya melihat lokasi, waktu, RT dan status terjadwal atau ditunda.|
|arsip|kode teks unik, sumber teks, tanggal date, tertulis bigint, baris JSONB, pemeriksa UUID, disetujui timestamptz|Identitas lembar menggunakan kode atau pasangan tanggal dan sumber. Baris berurutan memuat jenis asli, baku?, ragu, gram, harga, tertulis dan nilai hitung. Tidak ada FK ke buku uang.|
|nama_arsip, tautan_arsip|arsip teks, posisi smallint, baku dan alasan teks, bukti teks|Perubahan ejaan disimpan terpisah. Hanya bukti sah yang dapat dibandingkan. Satu bukti hanya boleh dirujuk satu lembar.|
|titipan|kode unik, nasabah dan rt dari riwayat, tanggal date, sumber, petugas, dibuat timestamptz, baris JSONB, kiriman?, status, sah? dan batal? date|Setiap baris memuat id material, jenis, gram integer, harga dan nilai rupiah. Server memeriksa harga dan presisi. Setelah sah, nomor sama masuk ke setoran.nomor_bukti dan detail_setoran untuk Flutter.|
|kiriman|kode, rt, tanggal date, pengirim, kirim dan terima? JSONB, penerima?, diperiksa? date, status, alasan?|Jumlah gram per jenis dihitung dari bukti. Kekurangan menahan seluruh kiriman. Riwayat pemeriksaan dan retur tersimpan di jejak.|
|kantong|kode unik, titik, lokasi, rt, tanggal date, jam time, petugas, jenis, gram integer, nasabah?, bukti?|Satu kantong per jenis dan satu bukti terkait. Pemilik, tanggal dan gram harus cocok. Belum sah tetap terpisah dari stok jual.|
|jurnal|ref unik, tanggal date, nasabah?, kategori, tabungan dan kas bigint bertanda, petugas, sumber, keterangan, bukti?|Satu baris penarikan memiliki dua delta negatif sama. Biaya hanya kas, kredit dan koreksi hanya tabungan. Koreksi menyimpan rujukan ke bukti sah.|
|penjualan, detail_jual, pembayaran|pembeli, diserahkan timestamptz, material_id UUID, jumlah numeric(14,3), harga_rp numeric(16,0), diterima timestamptz, nominal_rp, referensi|RPC pilot memeriksa stok dan sisa tagihan. View buku_rw menggabungkan pembayaran aktual dan jurnal tanpa menyalin penerimaan.|
|mutasi_stok|material_id UUID, delta numeric(14,3), satuan, waktu, jenis, sumber_id UUID, pencatat_id UUID|Angka bertanda per sumber dan material. Laporan baru hanya menghitung kg. Satuan lama yang lain tetap di pilot.|
|aduan, jejak|bukti, alasan, keputusan?, waktu, akun, pelaku, objek, sebelum? dan sesudah? JSONB|Pemilik membuat aduan. RW menanggapi. Pemicu basis data menyimpan perubahan sebelum dan sesudah. Layar menampilkan 500 kejadian terbaru.|
|tutup, permintaan|bulan date, petugas UUID, akun_id dan kunci UUID, operasi, payload dan hasil JSONB|Kunci permintaan yang sama dan isi yang sama mengembalikan hasil pertama. Bulan yang ditutup dan bulan sebelumnya menolak pembukuan baru.|
|kunjungan|tanggal date, halaman teks dari daftar tetap, sesi UUID, perangkat UUID acak|Satu tampilan satu baris, sesi berakhir setelah 30 menit tanpa aktivitas. Angka tidak mengandung ID nasabah. Pengaktifan di luar latihan terpisah.|

### Kontrak layanan

- Portal publik memakai `publik_rw()` dan dapat mencatat tampilan melalui `kunjung_rw(halaman,sesi,perangkat)`. Fungsi publik tidak menerima atau menampilkan bukti nasabah. Aktifkan statistik hanya setelah memutuskan kebijakan penyimpanan, pemberitahuan pengunjung dan pembatasan trafik.
- Klien masuk lewat Supabase Auth. `POST /rest/v1/rpc/baca_rw` dengan badan `{}` mengembalikan data sesuai profil dari `auth.uid()`. Warga hanya menerima rekening dan bukti sendiri. RT hanya menerima wilayah tugas dan tidak mendapat jurnal. RW memeriksa seluruh wilayah. Bendahara membaca rekening dan buku uang. Daftar, pencarian, tampilan cetak dan unduhan memakai hasil terbatasi ini.
- `POST /rest/v1/rpc/ubah_rw` menerima `{aksi,data,kunci}`. Kunci UUID baru untuk satu tindakan, gunakan kembali saat mencoba ulang isi yang sama. Validasi dilakukan di server. PT400 berarti isian salah, PT403 akses tidak diizinkan dan PT409 konflik yang perlu diperiksa. Basis data mengambil kunci transaksi pilot sebelum memeriksa sisa saldo.
- Aksi RW meliputi `arsip`, `nama_arsip`, `tautkan`, `periksa`, `kembali`, `jawab`, `tarif`, `anggota`, `jadwal`, `awal`, `kas_awal`, `koreksi` dan `tutup`. RT menggunakan `setor`, `ajukan`, `perbaiki`, `batal`, `kirim` dan `kantong`. Warga dapat mengirim `aduan`. Bendahara memakai `tarik`, `biaya`, serta RPC lama `catat_penjualan` dan `catat_pembayaran`.
- Contoh format impor ada di [arsip.json](../apps/portal/demo/arsip.json). Ubah kode dan identitas sumber hanya untuk lembar yang memang berbeda. Salinan contoh tidak disertakan dalam paket produksi. Pratinjau memerlukan persetujuan eksplisit. Referensi dan tanggal yang sama ditolak walau isi diubah.
- Android dan Flutter web dapat menampilkan saldo melalui `--dart-define=LAYANAN_RW=true` setelah migrasi di lingkungan pengujian. Versi Flutter demo lama memakai data terpisah dan tidak memanggil database latihan Node. Dalam mode non-demo, riwayat lama tetap membaca bukti yang disahkan dari `bank.setoran`. Akses petugas RT dan RW baru melalui modul web.

### Latihan dan pemeriksaan

Pada mode latihan pilih **Pengurus RW**, lalu **Rekap per Jenis** untuk membandingkan satu lembar, mencoba cetak atau impor ulang. Beralih ke **Setoran Terverifikasi**, pilih Januari 2027 dan RT 01. Periksa 2 bukti, 3 rincian, 9 kg dan Rp16.500 di Excel. Pada **Laporan Bulanan** untuk semua RT cocokkan 4 penyetor, 13 kg, Rp28.500, tabungan akhir Rp58.500, kas Rp123.000, stok jual 0 kg dan 2 kg menunggu identifikasi.

**Nasabah** memilih Siti, mencari jadwal, membuka S-001 dan melaporkan kesalahan. Jelaskan saldo Rp20.500 setelah penarikan. **Petugas RT** mencatat contoh baru dengan dua jenis, memeriksa nama dan total, lalu mengirim. **RW** mencatat kekurangan 0,2 kg, meminta pemeriksaan, dan mengesahkan setelah timbang ulang cocok. **Bendahara** membukukan penjualan dan menerima pembayaran sebagian. Minta peserta mengulang tanpa bantuan, lalu catat langkah yang membingungkan.

### Batas sebelum digunakan bersama warga

- Pengujian lokal meniru identitas Auth pada PostgreSQL PGlite. Pemilih peran hanya untuk data latihan di loopback. Jangan menyimpan data pribadi nyata di sana. Uji akun sebenarnya, token kedaluwarsa, pemulihan dan transaksi dua koneksi pada staging.
- API pembacaan memuat data sesuai peran dalam satu permintaan. Ukur volume sebelum memperluas pilot. Tambahkan paginasi atau agregasi sisi server untuk riwayat panjang. Saat percobaan koneksi gagal, formulir bertahan selama dialog tetap terbuka. Belum ada antrean luring setelah peramban ditutup.
- Tutup buku adalah kunci penulisan. Tampilan historis kiriman dan identifikasi mengikuti status terakhir. Tetapkan prosedur snapshot laporan final, koreksi berat fisik setelah sah, pencairan bertahap dan penanganan rekening keluar sebelum rilis. Koreksi nilai sudah tertaut. Perubahan stok fisik sesudah sah memerlukan rekonsiliasi terpisah.
- Belum ada koneksi ke situs resmi, data warga, atau buku lama. Periksa rute menu bersama admin, batasi peran pilot lama, siapkan penugasan RT dan pemeriksa RW, dan pastikan hanya satu alur dipakai oleh tiap kegiatan.
