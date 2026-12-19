# Blueprint pengembangan Bank Sampah Klasik

**Pilihan teknis untuk pilot:** gunakan Flutter dan Dart untuk aplikasi Android warga/petugas dan dashboard web bendahara. Gunakan Supabase Auth untuk akun dan PostgreSQL untuk transaksi. Untuk warga yang hanya ingin membaca jadwal atau berita, sediakan halaman HTML di situs RW atau halaman publik terpisah yang ditautkan oleh admin RW. Akses hosting dan cara pemasangan menu menunggu D-05.

**Versi 0.3, 1 Desember 2026.** Dokumen mandiri ini menjadi acuan kebutuhan produk, implementasi, hosting, dan rilis.
## Layanan digital Vila Bukit Tidar, RW XI Kelurahan Merjosari

| Informasi | Keterangan |
|---|---|
| Versi | 0.3, 1 Desember 2026 |
| Status | Rancangan untuk validasi lapangan dan pembuatan prototipe |
| Pengguna | Warga penyetor, petugas timbang, bendahara atau pengurus bank sampah |
| Pembaca dokumen | Pengurus RW, tim pengembang, desainer, dan penguji |
| Pemeliharaan | Edit dokumen ini sebagai acuan bersama. Tunjuk satu pengelola dokumen saat uji lapangan. |

## 1. Tujuan dan ukuran keberhasilan

Saat warga menyerahkan material, petugas cukup mencatat sekali. Catatan yang sama menjadi bukti untuk penyetor, menambah stok depo, dan menjadi dasar laporan pengurus. Warga bisa membuka aplikasi untuk mengecek setoran pribadi. Pengunjung situs RW bisa melihat jadwal dan hasil kegiatan yang sudah diterbitkan.

Untuk pilot, ikuti satu kegiatan timbang sampai material dijual dan laporannya diperiksa. Gunakan ukuran berikut sebagai sasaran awal yang dapat disesuaikan setelah observasi.

| Pertanyaan pilot | Cara menilai |
|---|---|
| Apakah aplikasi bisa dipakai saat antrean berjalan? | Ukur waktu pencatatan setoran dua material. Bandingkan dengan cara lama pada sesi yang sama. Catat langkah yang membuat petugas berhenti atau meminta bantuan. |
| Apakah bukti warga benar? | Cocokkan semua bukti pada sesi pilot dengan lembar pembanding. Target nol transaksi ganda dan nol setoran yang masuk ke akun warga lain. |
| Apakah laporan bisa dijelaskan? | Bendahara mencocokkan stok akhir per material dengan timbang fisik, dan total penerimaan dengan bukti pembayaran. Setiap selisih memiliki penjelasan sebelum publikasi. |
| Apakah warga mengerti layar utama? | Minta warga menemukan bukti terakhir dan jadwal berikutnya tanpa dituntun. Jadikan kesulitan yang berulang sebagai prioritas revisi. |

### Dasar rancangan

RW XI telah mendokumentasikan depo pusat, dukungan timbangan, dan kerja sama pengumpulan jelantah. Liputan kegiatan perdana juga mencatat bahwa sebagian material langsung dijual dan sebagian disimpan. Karena itu sistem mencatat **setoran, penjualan, dan pembayaran sebagai tiga kejadian terpisah**. [Kerja sama RW XI dan Human Roots](https://rw11merjosari.org/2026/01/23/rw-xi-merjosari-teken-mou-dengan-human-roots-wujudkan-kemandirian-ekonomi-dan-lingkungan-berkelanjutan/) · [Penimbangan perdana, 1 Februari 2026](https://ketik.com/malang/daerah/gebrakan-rw-11-merjosari-malang-klasik-bank-sampah-resmi-beroperasi-langsung-hasilkan-cuan)

Keputusan produk yang sudah dipilih adalah Android untuk petugas dan warga, riwayat pribadi untuk warga, web pengurus, dan akses informasi dari situs RW. Cara pengurus mengidentifikasi penyetor, pembagian hasil, serta satuan aktual tiap material masih perlu diperiksa di lapangan. Seluruh contoh angka dalam dokumen ini adalah simulasi.

## 2. Batas versi pertama

| Masuk versi pertama | Kegunaan langsung |
|---|---|
| Akun warga dan petugas, akses sesuai peran | Membuka riwayat yang tepat dan mengetahui siapa yang membuat transaksi. |
| Setoran multi-material dan bukti digital | Satu kedatangan menghasilkan satu bukti, meskipun ada beberapa jenis material. |
| Stok, penjualan, dan penerimaan pembayaran | Menjelaskan barang yang masih di depo dan uang yang sudah diterima. |
| Jadwal, laporan agregat, tautan berita RW | Memberi warga alasan membuka layanan sebelum dan sesudah menyetor. |
| Koreksi terlacak dan unduhan rekap | Membetulkan salah timbang serta menyiapkan bahan rapat tanpa mengetik ulang. |

**Fitur bersyarat.** Tabungan rupiah dan pencairan baru dirancang setelah pemilik dana, penetapan harga, dan mekanisme pembayaran kepada warga disepakati. Jika hasil menjadi kas bersama, prioritaskan rincian penggunaan dana yang disahkan bendahara. Sebelum itu, laporan publik menggunakan istilah *penerimaan penjualan*. Pembukuan iuran sampah, penjemputan sesuai permintaan, peringkat warga, dan toko hadiah berada di luar versi pertama.

## 3. Peran dan akses

| Peran | Boleh melihat | Boleh melakukan |
|---|---|---|
| Pengunjung | Jadwal, material diterima, berita terkait, laporan terbit | Membuka informasi tanpa akun. |
| Warga | Informasi publik, bukti pribadi, ringkasan kolektif yang diterbitkan | Masuk, melihat rincian setoran sendiri, menyampaikan nomor bukti ke petugas bila ada kesalahan. |
| Petugas | Daftar penyetor secukupnya untuk memilih orang yang tepat, transaksi sesi tugas | Membuat setoran, menunjukkan bukti, mengajukan koreksi. |
| Bendahara/pengurus | Buku transaksi, stok, penjualan, pembayaran, laporan internal | Mengelola material dan jadwal, menyetujui koreksi, mencatat penjualan/pembayaran, menerbitkan laporan. |

**Usulan aktivasi untuk pilot.** Pengurus mendaftarkan petugas dan menghubungkan akun warga dengan data penyetor melalui undangan sekali pakai setelah identitas dikonfirmasi. Jika warga belum memasang aplikasi, petugas tetap dapat mencatat memakai nomor anggota internal. Saat akun diaktifkan, riwayat terhubung ke nomor anggota tersebut. Nama serupa dibedakan dengan RT dan nomor anggota. Pemulihan akses dilakukan melalui verifikasi ulang oleh pengurus. Pilihan cara masuk final dicatat dalam keputusan D-03.

## 4. Alur layanan dan aturan transaksi

### Setoran sampai bukti warga

1. Petugas menekan **Catat setoran**. Tanggal, sesi, dan nama petugas terisi otomatis. Petugas memilih **Perorangan** atau **Kolektif RT** sesuai praktik yang sudah dikonfirmasi.
2. Pada setoran pribadi, petugas mencari anggota dan mencocokkan nama, RT, serta nomor anggota. Pada setoran kolektif, petugas memilih RT. Bila asal belum jelas, simpan sebagai draf sampai terkonfirmasi.
3. Petugas menambahkan material dan hasil timbang. Satuan mengikuti katalog. Nilai harus positif. Baris dengan satuan berbeda ditampilkan terpisah. Petugas memeriksa ringkasan bersama penyetor lalu menekan **Simpan setoran**.
4. Server mengesahkan transaksi dan menerbitkan satu nomor bukti. Layar menampilkan nomor, tanggal, asal, rincian material, petugas dan status. Tindakan berikutnya adalah **Setoran berikutnya** atau **Bagikan bukti** melalui menu berbagi perangkat.
5. Setoran pribadi muncul di **Riwayat saya** milik penyetor. Setoran kolektif tampil di rekap RT. Bila suatu hari ada pencatatan rumah tangga sebelum penggabungan, perlakukan serah terima ke depo sebagai perpindahan material agar berat yang sama tidak dihitung dua kali.

**Contoh.** Bu Ani menimbang sendiri 3 kg kardus. Ia akan melihat bukti 3 kg pada riwayat pribadinya. Jika RT 10 datang dengan 12 kg botol dan 8 kg kardus yang sudah tercampur dari beberapa rumah, sistem menyimpan satu bukti untuk RT 10. Pembagian kontribusi antarwarga membutuhkan data penimbangan asal.

### Stok sampai laporan

1. Pengurus menetapkan tanggal mulai dan stok awal per material dari hitung fisik. Simpan petugas pencatat dan sumber angka untuk rekonsiliasi.
2. Bendahara memilih pembeli, tanggal serah terima, material, kuantitas aktual dan harga per satuan. Harga disimpan pada baris penjualan agar riwayat tetap benar ketika harga berikutnya berubah. Penjualan yang disahkan mengurangi stok.
3. Saat uang diterima, catat tanggal dan nominal serta referensi bukti. Satu penjualan dapat memiliki beberapa pembayaran. Status dihitung dari total pembayaran: **Belum dibayar**, **Sebagian**, atau **Lunas**. Sistem menolak pembayaran melebihi sisa tagihan.
4. Pada akhir periode, bendahara membandingkan stok dengan barang fisik dan penerimaan dengan bukti bayar. Setiap koreksi memuat transaksi asal, alasan, pelaku, dan waktu. Koreksi yang menyebabkan stok negatif dikembalikan untuk pemeriksaan.
5. Bendahara melihat pratinjau laporan, lalu memilih **Terbitkan**. Halaman publik menampilkan periode dan tanggal terbit. Jika angka lama dikoreksi, buat revisi laporan dengan tanggal dan alasan serta pertahankan versi sebelumnya dalam arsip pengurus.

**Rumus.** Stok akhir per material dan satuan = stok awal + setoran sah − kuantitas terjual ± penyesuaian disetujui. Penerimaan bulan berjalan = pembayaran yang benar-benar diterima pada bulan tersebut. Nilai penjualan mengikuti tanggal penyerahan barang. Sisa tagihan = nilai penjualan − seluruh pembayaran terkait. Jangan menjumlah kg dengan liter atau mengubah liter menjadi kg tanpa aturan konversi yang tervalidasi.

## 5. UI/UX

## 6. Spesifikasi pembangunan

**Arsitektur usulan.** Flutter Android untuk petugas dan warga. Flutter Web untuk pekerjaan pengurus, dengan komponen dan aturan validasi yang dapat dipakai bersama. Supabase Auth dan PostgreSQL menjadi usulan layanan akun dan data terpusat. Situs RW menyediakan menu **Bank Sampah** menuju halaman publik responsif. Alamat subdomain, pengelola hosting dan cara menempatkan tautan ditentukan bersama admin situs. Berita memakai tautan artikel RW yang dikurasi agar pengurus cukup menerbitkan tulisan sekali.

| Data inti | Kolom dan relasi yang menentukan perilaku |
|---|---|
| Akun, anggota, RT | ID stabil, peran, status aktif, RT, hubungan akun ke anggota. Satu akun warga dapat melihat bukti anggota yang terhubung dengannya. |
| Material | ID, nama tampilan, satuan, presisi, status diterima. Penonaktifan material mempertahankan transaksi lama. |
| Setoran dan detail | ID permintaan unik, nomor bukti unik, jenis asal, anggota atau RT, sesi, petugas, waktu, status. Setiap detail memuat material, kuantitas dan satuan saat dicatat. |
| Mutasi stok | Material, satuan, perubahan kuantitas, waktu, tipe kejadian dan referensi setoran/penjualan/penyesuaian. Satu kejadian hanya boleh membukukan mutasi sekali. |
| Penjualan dan pembayaran | Pembeli, tanggal penyerahan, baris kuantitas dan harga, penerimaan bertanggal, pembuat transaksi, serta referensi bukti. Gunakan tipe desimal untuk kuantitas dan nilai uang. |
| Koreksi dan laporan | Alasan, sebelum/sesudah, pengusul, penyetuju, waktu. Laporan menyimpan periode, angka terbit, nomor revisi dan penerbit. |
| Konten publik | Jadwal, lokasi, status jadwal, kontak resmi dan tautan berita yang disetujui. |

**Konsistensi.** Server memeriksa hak akses dan menyimpan transaksi serta seluruh mutasi stok dalam satu transaksi basis data. Ketukan ganda dan percobaan ulang harus menghasilkan bukti yang sama. Untuk dua penjualan bersamaan, periksa stok saat transaksi dikunci agar kuantitas tersedia tidak terjual dua kali. Gunakan waktu lokal Asia/Jakarta untuk batas periode laporan.

**Privasi dan kelangsungan operasional.** Batasi akses baris data warga di server. Portal publik hanya mengambil agregat terbit, jadwal, dan berita. Simpan kunci layanan berhak istimewa di server. Sebelum memakai data nyata, pengurus menunjuk pemilik akun layanan, penanggung jawab pemulihan akun, dan tujuan cadangan. Uji pemulihan cadangan pada lingkungan terpisah. Jika koneksi depo sering putus, validasi kebutuhan antrean offline sebelum pilot diperluas. Untuk pilot daring, saat jaringan terputus, bukti sah baru terbit setelah server mengonfirmasi.

## 7. Kriteria penerimaan

| ID | Skenario uji | Lulus jika |
|---|---|---|
| U-01 | Anggota A setor 3 kg kardus. Anggota B mencoba membuka nomor bukti A melalui tautan langsung. | A melihat bukti sendiri. Permintaan B ditolak server dan tidak membocorkan rincian. |
| U-02 | RT 10 setor 12 kg botol dan 8 kg kardus. Petugas mengetuk Simpan dua kali atau mengulang setelah koneksi terputus. | Satu bukti berisi dua baris, stok naik tepat satu kali, dan transaksi muncul sebagai kolektif. |
| U-03 | Jual 10 kg dari 12 kg botol dengan harga simulasi Rp2.000/kg. Pembeli membayar Rp12.000. | Stok botol 2 kg, kardus tetap 8 kg, nilai jual Rp20.000, penerimaan Rp12.000, sisa tagihan Rp8.000. |
| U-04 | Sisa Rp8.000 dibayar bulan berikutnya. | Tagihan menjadi lunas. Bulan penjualan tetap mencatat Rp20.000 penjualan dan Rp12.000 penerimaan. Bulan berikutnya mencatat Rp8.000 penerimaan. |
| U-05 | Dua pengurus hampir bersamaan menjual masing-masing 2 kg saat stok tinggal 2 kg. | Hanya satu penjualan disahkan. Yang lain melihat stok terbaru dan pesan perbaikan. |
| U-06 | Petugas salah ketik berat dan mengajukan koreksi setelah laporan terbit. | Nilai asal, alasan dan pelaku dapat ditelusuri. Laporan publik berubah setelah revisi disahkan dan diterbitkan. |
| U-07 | Tamu membuka situs dari tautan WhatsApp. | Jadwal dan laporan terbit terbaca pada layar 360 px tanpa geser horizontal. Nomor anggota, kontak pribadi, dan transaksi individu tidak tampil. |
| U-08 | Masukkan nilai 0, nilai negatif, 2,5 kg, dan material dengan satuan berbeda. | Nilai tidak valid mendapat pesan pada kolom terkait. Nilai desimal tersimpan benar. Rekap mengelompokkan satuan. |
| U-09 | Riwayat warga masih kosong atau pencarian anggota menghasilkan dua nama serupa. | Layar kosong memberi petunjuk yang relevan. Petugas dapat membedakan anggota dari RT dan nomor anggota sebelum menyimpan. |

## 8. Urutan implementasi dan pembaruan PRD

| Tahap | Hasil yang ditunjukkan | Syarat untuk lanjut |
|---|---|---|
| Observasi | Ikuti satu setoran hingga menjadi catatan pengurus. Ambil contoh bukti yang disamarkan, daftar material, dan satuan. | Petugas menjelaskan asal setoran dan titik timbang. Bendahara menjelaskan alur penjualan serta arus uang. |
| Prototipe | Uji form petugas, bukti warga, stok bendahara, serta beranda publik dengan data simulasi. | Pengguna tiap peran menyelesaikan tugas utama. Revisi istilah dan urutan input dari temuan uji. |
| Implementasi inti | Akun dan akses → setoran dan bukti → stok → penjualan dan pembayaran → laporan dan portal. | Skenario U-01 hingga U-09 lulus. Pengurus memeriksa contoh laporan. |
| Pilot operasional | Jalankan pada sesi yang disepakati. Cocokkan transaksi dengan catatan pembanding dan stok fisik. | Pengurus menyetujui hasil, cara penanganan selisih, cadangan, dan penanggung jawab operasional sebelum perluasan. |

### Keputusan yang perlu diisi setelah observasi

| ID | Tanyakan kepada | Bukti atau keputusan yang dicatat | Dampak pada produk |
|---|---|---|---|
| D-01 | Petugas RT dan depo | Di titik mana nama dan berat tiap rumah tersedia? Bawa contoh satu catatan perorangan atau kolektif. | Menentukan penerbit bukti, pilihan asal, dan isi riwayat warga. |
| D-02 | Bendahara | Kepada siapa hasil penjualan diberikan? Kapan harga ditetapkan? Bagaimana transaksi belum lunas dicatat? | Menentukan kebutuhan tabungan pribadi atau laporan kas bersama. |
| D-03 | Pengurus keanggotaan | Data pengenal apa yang sudah dipakai? Bagaimana warga tanpa HP atau yang berganti nomor mendapatkan kembali riwayat? | Menetapkan aktivasi akun, pemulihan, dan penanganan anggota lama. |
| D-04 | Petugas timbang | Apa satuan tiap material, ketelitian timbangan, perangkat yang dipakai, dan kondisi sinyal di depo? | Menetapkan katalog, presisi input, serta prioritas dukungan offline. |
| D-05 | Admin situs dan pengurus RW | Siapa memasang menu, mengelola hosting, menyetujui angka publik, dan memperbarui jadwal? | Menetapkan alamat portal, hak publikasi, kontak resmi, dan pemilik operasional. |

**Cara memperbarui.** Pertahankan ID keputusan dan uji yang sudah diberikan. Setelah wawancara, catat tanggal, peran pemberi konfirmasi, hasil, dan bukti yang boleh disimpan. Perbarui alur, layar, aturan data serta skenario uji yang terdampak dalam revisi yang sama. Naikkan versi setelah perubahan disepakati. Gunakan versi 1.0 setelah alur inti disetujui pengurus dan pilot diterima.

| Versi | Tanggal | Ringkasan perubahan | Status |
|---|---|---|---|
| 0.1 | 1 Desember 2026 | Rancangan awal Android dan web, alur transaksi, panduan visual, keputusan lapangan dan uji penerimaan. | Menunggu validasi pengurus |
| 0.2 | 1 Desember 2026 | Panduan hosting dan pengelolaan dokumentasi. | Rancangan pilot |
| 0.3 | 1 Desember 2026 | Hosting disatukan ke blueprint mandiri. Bagian UI/UX disediakan untuk referensi pilihan Arya. | Menunggu validasi lapangan |

## 9. Arsitektur, lingkungan, dan struktur proyek

Satu proyek Flutter menghasilkan aplikasi Android dan berkas web. Android membuka navigasi warga atau petugas sesuai hak akun. Dashboard mengutamakan tabel pada laptop dan kartu pada HP. Keduanya memanggil layanan yang sama. Perhitungan stok, pemeriksaan akses, dan pengesahan penjualan berada di server. Menu situs RW hanya mengarahkan pengunjung ke informasi publik.

| Pilihan | Cara menggunakannya |
|---|---|
| Flutter dan Dart | Bagikan formulir, navigasi, dan tema. Buat susunan layar berdasarkan peran dan lebar layar. |
| Inti Rust | Validasi berat dan rupiah, hitung nilai transaksi simulasi, format angka, dan susun CSV. Kompilasi sebagai WebAssembly untuk dasbor dan library native untuk Android. |
| Riverpod | Simpan status sesi akun, filter periode, data yang sedang dimuat dan draf form. Muat ulang stok serta riwayat setelah transaksi disahkan. |
| Supabase Auth, PostgreSQL, Data API dan fungsi transaksi | Auth mengidentifikasi akun. Kebijakan akses baris membatasi data yang dapat dibaca. Satu fungsi server mengesahkan seluruh bagian transaksi secara atomik. |
| Portal HTML, CSS, dan Rust | Kompilasi Rust ke WebAssembly dan unggah artefak statis ke proyek Pages portal. Situs RW dapat menautkan portal. Data publik berasal dari jadwal dan ringkasan terbit. |
| Hosting | Usulan pilot: Cloudflare Pages dengan dua proyek terpisah untuk dashboard dan portal, Supabase terkelola untuk backend. Distribusikan APK bertanda tangan ke peserta pilot. Pilih domain, pemilik akun, anggaran dan distribusi lebih luas bersama pengurus. |

**Cache dan koneksi.** Cache katalog material selama sesi dan tandai waktu pembaruan laporan publik. Setelah login berganti atau logout, bersihkan cache pribadi dan draf pengguna sebelumnya. Simpan draf timbang di perangkat selama permintaan belum terkonfirmasi, dengan ID permintaan tetap. Sesudah aplikasi dibuka kembali, cek status transaksi sebelum mengirim ulang. Simpan bukti resmi setelah server membalas. Sinkronisasi banyak transaksi offline perlu keputusan D-04.

**Target nonfungsional awal.** Pada pilot, ukur waktu hingga jadwal publik terbaca dan waktu konfirmasi simpan di jaringan depo. Sasaran awal masing-masing ≤3 detik pada persentil ke-95, diukur terpisah dari waktu pengguna mengetik. Catat perangkat, kondisi jaringan, dan jumlah sampel. Portal publik menggunakan judul halaman, deskripsi, tautan yang mudah dibagikan, dan HTML semantik. Dashboard privat memerlukan login dan diberi noindex. Tanggal laporan memakai WIB. Nominal dan berat dihitung dari desimal.

~~~text
README.md
docs/
  BLUEPRINT.md                 Spesifikasi dan alur operasional
  HOSTING.md                   Pemasangan di situs RW
  desain/                      Referensi UI
  rencana/                     Rencana implementasi
  README.md                    Indeks dokumentasi proyek
  PERUBAHAN.md                 Keputusan dan riwayat versi
  RILIS.md                     Catatan penerapan serta hasil uji per rilis
apps/
  bank_sampah/                 Proyek Flutter Android dan web
    lib/
      app/                     Navigasi, sesi, tema dan layout
      features/
        anggota/  setoran/  stok/  penjualan/  laporan/  jadwal/
      shared/                  Komponen dan format yang benar-benar dipakai bersama
    test/                      Perhitungan, tampilan dan perilaku formulir
  portal/                      Halaman publik jika hosting RW hanya mendukung tautan
crates/bank_sampah_core/       Logika transaksi Rust
supabase/
  migrations/                  Perubahan skema, hak akses dan fungsi transaksi
  tests/                       Uji integritas dan akses berbasis peran
  seed.sql                     Data sintetis untuk lingkungan pengembangan
~~~

**Konfigurasi.** Klien memakai SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, APP_ENV dan PUBLIC_PORTAL_URL. CI migrasi memakai DATABASE_URL yang disimpan sebagai secret. Kunci penandatanganan APK dan sandinya disimpan oleh pemilik rilis. Kunci istimewa Supabase hanya diperlukan pada proses admin tepercaya yang memang memerlukannya. Pisahkan proyek staging dan produksi. File contoh konfigurasi berisi nama variabel dan nilai contoh.

Referensi implementasi: [Flutter Web](https://docs.flutter.dev/platform-integration/web/faq), [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security).

## 10. Rancangan data dan kontrak layanan

**Relasi.** Satu RT memiliki banyak anggota. Satu setoran terhubung ke satu anggota atau satu RT dan berisi banyak baris material. Satu penjualan berisi beberapa material dan dapat menerima beberapa pembayaran. Setiap baris timbang dan jual memicu mutasi stok. Laporan terbit menyimpan salinan agregat periode agar koreksi internal dapat diperiksa sebelum dipublikasikan.

### Kamus skema PostgreSQL untuk migrasi pertama

Notasi berikut adalah spesifikasi, bukan migrasi produksi. PK berarti primary key, FK menunjuk tabel tujuan, UQ berarti unik, dan tanda ? berarti boleh kosong. ID entitas memakai uuid, waktu kejadian memakai timestamptz, kuantitas numeric(14,3), dan uang rupiah numeric(16,0). Gunakan FK dengan pembatasan penghapusan untuk catatan transaksi.

| Tabel | Kolom inti |
|---|---|
| rt | id PK, nomor text UQ |
| anggota | id PK, nomor text UQ, nama text, rt_id FK rt, aktif boolean |
| profil | akun_id PK FK auth.users, peran text, anggota_id? FK anggota UQ, aktif boolean |
| sesi_timbang | id PK, lokasi text, mulai timestamptz, selesai? timestamptz |
| petugas_sesi | sesi_id FK sesi_timbang, akun_id FK profil, PK gabungan keduanya |
| material | id PK, nama text, satuan text, presisi smallint, aktif boolean |
| setoran | id PK, nomor_bukti text UQ, sesi_id FK sesi_timbang, anggota_id? FK anggota, rt_asal_id FK rt, kolektif boolean, petugas_id FK profil, waktu timestamptz |
| detail_setoran | id PK, setoran_id FK setoran, material_id FK material, jumlah numeric(14,3), satuan text |
| penjualan | id PK, pembeli text, diserahkan timestamptz, pembuat_id FK profil |
| detail_jual | id PK, penjualan_id FK penjualan, material_id FK material, jumlah numeric(14,3), satuan text, harga_rp numeric(16,0) |
| pembayaran | id PK, penjualan_id FK penjualan, diterima timestamptz, nominal_rp numeric(16,0), referensi text, pembuat_id FK profil |
| koreksi | id PK, jenis_target text, target_id uuid, sebelum jsonb, usulan jsonb, alasan text, pengusul_id FK profil, waktu timestamptz, status text, pemeriksa_id? FK profil, diperiksa? timestamptz |
| mutasi_stok | id PK, material_id FK material, satuan text, delta numeric(14,3), waktu timestamptz, jenis text, sumber_id uuid, pencatat_id FK profil, alasan? text, UQ(jenis,sumber_id,material_id) |
| permintaan | akun_id FK profil, kunci uuid, operasi text, sidik_payload text, hasil jsonb, PK(akun_id,kunci) |
| laporan_terbit | id PK, periode date, revisi integer, agregat jsonb, alasan_revisi? text, penerbit_id FK profil, terbit timestamptz, UQ(periode,revisi) |
| jadwal | id PK, mulai timestamptz, lokasi text, kontak_resmi text, status text |
| berita | id PK, judul text, url text, tanggal date, terbit boolean |

Aturan migrasi: simpan RT asal pada saat setoran, termasuk untuk warga yang kelak pindah RT. Wajibkan anggota pada setoran perorangan dan kosongkan anggota pada transaksi kolektif. Satuan yang pernah dipakai dikunci, atau buat material baru saat satuan berubah. Tentukan pembulatan nilai baris ke rupiah secara konsisten sebelum menjumlah total penjualan. Untuk asal mutasi dan koreksi lintas tabel, fungsi server memvalidasi keberadaan dan jenis target. Hak penulisan tabel transaksi diberikan melalui fungsi yang memeriksa akun pemanggil. Siapkan indeks anggota(rt_id,nama), setoran(anggota_id,waktu), setoran(sesi_id,waktu), mutasi_stok(material_id,waktu), pembayaran(penjualan_id,diterima), dan penjualan(diserahkan).

Contoh SQL untuk dua aturan yang dapat diuji sebelum integrasi:

~~~sql
alter table setoran add constraint asal_valid check (
  (kolektif and anggota_id is null) or
  (not kolektif and anggota_id is not null)
);
alter table detail_setoran add constraint jumlah_positif check (jumlah > 0);
create index setoran_anggota_waktu on setoran (anggota_id, waktu desc);
~~~

### Kontrak API MVP

Usulan berikut memakai Supabase Data API dengan awalan /rest/v1. Nama setelah rpc/ adalah fungsi yang akan dibuat tim. GET untuk data terkurasi, POST untuk operasi bisnis dan pencarian terbatas. Fungsi membaca identitas dari sesi. Otorisasi juga berlaku pada akses langsung ke basis data lewat Data API. Balasan RPC sukses menggunakan HTTP 200.

| Rute | Pemanggil dan masukan | Bentuk keluaran |
|---|---|---|
| GET /jadwal_publik, /material_publik, /berita_publik, /laporan_publik | Tamu, filter periode bila relevan | Daftar kolom publik yang ditentukan, waktu pembaruan, revisi untuk laporan |
| POST /rpc/cari_anggota | Petugas sesi, teks pencarian dan sesi | Daftar terbatas berisi id, nama, RT dan nomor anggota |
| POST /rpc/catat_setoran | Petugas sesi, kunci, sesi, jenis asal, anggota atau RT, daftar material/kuantitas | id, nomor bukti, waktu sah, rincian dan satuan |
| GET /riwayat_saya | Warga, filter waktu dan paginasi | Daftar setoran pribadi berurutan terbaru |
| POST /rpc/buka_bukti | Warga pemilik, petugas berwenang, atau bendahara, id bukti | Bukti dan status koreksi |
| GET /stok_internal | Bendahara, filter material | Kuantitas per material dan satuan |
| POST /rpc/catat_stok_awal | Bendahara, kunci, tanggal, material, kuantitas, sumber hitung | ID mutasi dan saldo awal |
| POST /rpc/catat_penjualan | Bendahara, kunci, pembeli, waktu, baris material/jumlah/harga | ID penjualan, nilai jual, sisa tagihan |
| POST /rpc/catat_pembayaran | Bendahara, kunci, penjualan, waktu, nominal, referensi | ID pembayaran, sisa tagihan, status |
| POST /rpc/ajukan_koreksi, /rpc/putuskan_koreksi | Petugas mengirim target/alasan/usulan. Bendahara mengirim id, keputusan/alasan. Keduanya membawa kunci. | ID koreksi dan status |
| POST /rpc/pratinjau_laporan, /rpc/terbitkan_laporan | Bendahara, periode. Penerbitan membawa kunci dan versi pratinjau. | Agregat periode, revisi, waktu terbit jika disahkan |
| POST /rpc/simpan_jadwal, /rpc/simpan_material, /rpc/simpan_berita | Pengurus, id bila mengubah, kolom sesuai kamus data | ID dan status terbaru |

Contoh payload catat_setoran, dengan ID ilustratif yang diganti UUID pada implementasi:

~~~json
{"kunci":"req-1","sesi":"sesi-1","asal":"kolektif","rt":"rt-10","baris":[{"material":"botol","jumlah":"12.000"},{"material":"kardus","jumlah":"8.000"}]}
~~~

Contoh hasil yang diringkas: {"id":"s-1","nomor_bukti":"BS-0001","waktu":"2026-12-01T09:15:00+07:00","baris":[{"material":"botol","jumlah":"12.000","satuan":"kg"},{"material":"kardus","jumlah":"8.000","satuan":"kg"}]}. Kunci yang sama dan isi sama mengembalikan hasil semula. Isi berbeda dengan kunci lama menghasilkan konflik. Standarkan error domain pada lapisan repositori klien: 400 input invalid, 401 sesi berakhir, 403 akses ditolak, 404 data tidak tersedia, 409 stok atau revisi berubah, 500 gangguan layanan. Petakan kode bawaan database ke pesan Indonesia. Uji pemetaan terhadap respons API sesungguhnya di staging.

## 11. Hosting dan rilis

**Status:** usulan pilot. Alamat di bawah adalah contoh. Pemilik akun, persetujuan biaya, hak DNS dan jadwal rilis disepakati melalui D-05.

| Komponen | Lokasi usulan | Penanggung jawab dan isinya |
|---|---|---|
| Portal warga | Cloudflare Pages, proyek portal, calon alamat banksampah.rw11merjosari.org | Admin situs memasang menu Bank Sampah. Portal menampilkan informasi publik terbit dan tautan artikel RW. |
| Dashboard bendahara | Cloudflare Pages, proyek dashboard, calon alamat pengurus-banksampah.rw11merjosari.org | Tim aplikasi merilis hasil build Flutter Web. Login dan pemeriksaan akses di backend tetap wajib untuk data internal. |
| Akun dan transaksi | Proyek Supabase produksi milik pengurus, pilih region yang sesuai saat provisioning | PostgreSQL menyimpan bukti, mutasi, pembayaran dan laporan. Aplikasi Android dan dashboard memakai URL backend produksi yang sama. |
| Android | APK pilot bertanda tangan di perangkat peserta, AAB untuk distribusi lewat Play jika disetujui | Penanggung jawab rilis memegang kunci penandatanganan dan catatan versi. Android terhubung ke backend melalui internet. |
| Kode dan dokumen | Satu repository dengan akses tim | Commit menyimpan riwayat kode dan docs. Data transaksi aktual berada di backend. |

### Dari lokal ke staging
1. Siapkan proyek Supabase staging dan data sintetis. Terapkan migrasi, RLS, katalog contoh dan akun uji tiap peran. Gunakan proyek produksi terpisah untuk warga sebenarnya.
2. Siapkan konfigurasi publik per lingkungan sesuai blueprint. Simpan kredensial migrasi, token deploy dan kunci tanda tangan di pengelola secret. Untuk proses lokal gunakan file konfigurasi yang diabaikan Git.
3. Build dashboard dengan Flutter SDK yang versinya dikunci di repo dan build portal Rust dengan konfigurasi staging. Unggah `apps/bank_sampah/build/web` ke proyek dashboard dan `apps/portal/dist` ke proyek portal. [Panduan rilis](RILIS.md)
4. Gunakan alamat pages.dev staging untuk uji. Konfigurasikan URL redirect login sesuai alamat lingkungan. Jika memakai URL dashboard berbasis path, uji refresh dan buka langsung halaman internal agar fallback SPA bekerja. Folder aset yang hilang harus terdeteksi saat uji build.
5. Untuk pilot Android, atur signing rilis terlebih dahulu, lalu flutter build apk --release --dart-define-from-file=config/staging.json. Pasang pada HP uji dan cocokkan transaksi dengan dashboard staging.

### Hubungkan ke RW dan rilis produksi
1. Buat akun layanan di bawah kendali pengurus dengan akses pemulihan dan penanggung jawab pengganti. Tetapkan biaya yang disetujui, siapa yang menerima pemberitahuan kuota, dan jadwal pemeriksaan pemakaian.
2. Siapkan proyek produksi dan deploy portal serta dashboard dengan konfigurasi produksi. Ulangi migrasi yang sudah diuji, siapkan katalog dan stok awal yang disahkan. Jangan ikut memasukkan akun atau transaksi simulasi.
3. Daftarkan masing-masing calon subdomain pada **Custom domains** di proyek Pages yang sesuai. Jika DNS dikelola penyedia lain, admin DNS menambah CNAME dari masing-masing subdomain ke host pages.dev proyek terkait, mengikuti instruksi verifikasi. Periksa konflik record dan tunggu status aktif serta HTTPS valid. Domain utama RW tetap bisa dikelola pada penyedia sekarang.
4. Perbarui URL redirect Auth produksi, lalu uji portal dari WhatsApp, login bendahara, tautan langsung ke bukti pribadi, refresh dashboard, dan transaksi U-02. Baru setelah itu minta admin RW menambahkan menu Bank Sampah. Jika DNS belum tersedia, pilot tetap dapat berjalan pada URL staging dengan data contoh.
5. Rilis APK produksi bertanda tangan dengan application ID dan strategi versi yang ditetapkan tim. Tandai aplikasi staging secara visual dan gunakan application ID berbeda untuk mencegah salah input.

### Biaya, pemeliharaan, dan pemulihan
Biaya yang diperiksa meliputi hosting web, database/komputasi, penyimpanan, transfer data, cadangan, serta distribusi bila memakai toko aplikasi. Periksa paket dan batas aktual sebelum membeli. Subdomain memakai domain RW yang sudah dimiliki. Perpanjangan domain tetap mengikuti pengelola RW. Mulai dari kebutuhan pilot dan evaluasi kapasitas dengan data penggunaan.

Sebelum update, catat versi web, APK dan migrasi. Uji migrasi yang tetap kompatibel dengan APK lama. Rilis perubahan backend lebih dahulu bila klien lama tetap dapat bekerja, lalu dashboard dan APK. Simpan artefak web sebelumnya. Jika web baru bermasalah, tayangkan kembali artefak stabil. Jika transaksi terpengaruh, hentikan input sementara dan rekonsiliasi bukti. Perbaiki schema/data dengan migrasi korektif yang sudah diuji. Memulihkan seluruh database dapat menghilangkan transaksi setelah titik cadangan.

Usulan awal: cadangkan data setiap hari dan sebelum migrasi berisiko. Periksa fitur backup yang tersedia pada paket Supabase terpilih. Tetapkan tujuan salinan terpisah, siapa yang dapat membukanya dan berapa lama disimpan. Jika kelak menyimpan berkas di Storage, siapkan salinan berkas tersendiri. Uji restore ke lingkungan terpisah, cocokkan jumlah bukti dan saldo stok, lalu catat hasilnya sebelum produksi.

#### Dokumentasi penyedia
- [Build Flutter Web](https://docs.flutter.dev/deployment/web)
- [Build dan signing Android](https://docs.flutter.dev/deployment/android)
- [Custom domain Cloudflare Pages](https://developers.cloudflare.com/pages/configuration/custom-domains/)
- [Routing Pages](https://developers.cloudflare.com/pages/configuration/serving-pages/)
- [Cadangan Supabase](https://supabase.com/docs/guides/platform/backups)

## 12. Tiket dan prompt eksekusi

| Selesai | Tiket | Hasil yang harus dapat ditunjukkan |
|---|---|---|
| [ ] | T01 Validasi D-01 sampai D-05 | Observasi satu setoran, catat keputusan atau pemilik pertanyaan yang masih terbuka. |
| [ ] | T02 Prototipe alur utama | Simulasi timbang sampai bukti warga pada HP, stok dan pembayaran pada laptop. Uji istilah dengan pengguna. |
| [ ] | T03 Setup staging | Flutter Android dan web berjalan. Migrasi staging bisa diulang pada basis data kosong, konfigurasi contoh tersedia. |
| [ ] | T04 Akun, keanggotaan, katalog, sesi | Pengguna terhubung ke peran dan sesi yang benar. Petugas dapat membedakan dua nama serupa. |
| [ ] | T05 Setoran sampai riwayat | Satu proses utuh: input di Android, bukti warga, stok internal. Jalankan U-01, U-02, U-08 dan U-09. |
| [ ] | T06 Penjualan dan pembayaran | Lulus U-03, U-04 dan U-05. Bendahara dapat menelusuri tagihan sampai pembayaran. |
| [ ] | T07 Koreksi, laporan dan publikasi | Lulus U-06. Ekspor CSV sesuai periode. Agregat publik sesuai revisi terbit. |
| [ ] | T08 Portal dan integrasi situs RW | Jadwal, material, berita dan laporan bisa dibuka dari HP. Lulus U-07. Uji tautan di staging sebelum admin RW memasang menu. |
| [ ] | T09 Pilot dan rilis | Jalankan semua uji, ukur waktu, cocokkan catatan satu siklus, uji pemulihan cadangan dan tetapkan pengelola. Distribusi produksi setelah pengurus menerima pilot. |

**Aturan proyek.** Kerjakan satu tiket per perubahan. Gunakan angka dan data anggota sintetis saat pengembangan. Setiap fitur merujuk pada alur PRD dan hasil uji. Logika pengesahan tetap di server. Untuk migrasi data yang sudah digunakan, siapkan migrasi tambahan dan rencana pemulihan. Catat perubahan aturan pengurus pada keputusan D terkait. Jika pilot gagal, hentikan entri pada versi bermasalah, simpan bukti transaksi terakhir, cocokkan dengan cadangan dan catatan timbang sebelum membuka sesi berikutnya.

**Prompt awal sesi**

> Baca docs/BLUEPRINT.md. Kerjakan tiket [ID dan judul]. Sebutkan keputusan lapangan yang berpengaruh, implementasikan alur lengkap sampai hasil yang tercantum, dan jalankan skenario uji terkait. Gunakan data sintetis di staging. Laporkan apa yang dapat dicoba, hasil pengujian, dan hal yang masih belum terverifikasi.

**Prompt pemeriksaan sebelum rilis**

> Tinjau perubahan terhadap U-01 hingga U-09, hak baca/tulis tiap peran, konsistensi stok dan waktu penerimaan, aksesibilitas, tampilan HP, serta metadata halaman publik. Gunakan pemeriksaan kode dan tes integrasi defensif. Untuk setiap masalah, cantumkan dampaknya bagi warga atau pengurus, perbaikannya, dan hasil uji ulang. Mintakan keputusan pengurus untuk aturan bisnis yang masih terbuka.


