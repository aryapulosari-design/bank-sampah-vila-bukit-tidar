# Rencana implementasi Bank Sampah Klasik

> Untuk pelaksana, gunakan Superpowers Executing Plans dan jalankan pengujian pada setiap bagian.

**Tujuan** menyediakan alur setoran sampai publikasi lewat Android, dashboard web, dan portal publik.

**Arsitektur** Flutter berbagi tema dan akses data. PostgreSQL mengesahkan perubahan buku transaksi dan Supabase Auth mengidentifikasi pemanggil. Portal HTML membaca data terbit.

**Acuan** [Blueprint](../../../BLUEPRINT.md), terutama T01–T09 dan U-01–U-09.

- [ ] T01. Catat usulan teknis pada `docs/PERUBAHAN.md` dan pertanyaan yang perlu dijawab pengurus untuk D-01–D-05.
- [x] T02–T03 lokal. Siapkan build Android dan web di `apps/bank_sampah` serta portal di `apps/portal`. Uji layar awal, pencarian anggota, dan navigasi peran dengan data simulasi. Sediakan konfigurasi staging dan produksi terpisah.
- [ ] T03 staging. Terapkan migrasi dan uji Auth serta transaksi melalui Data API proyek staging RW.
- [x] T04–T05. Buat tabel dan fungsi akses di `supabase/migrations`. Uji SQL mencakup duplikasi bukti, akses antarwarga, dan presisi. Formulir petugas dan riwayat terhubung ke kontrak tersebut.
- [x] T06. Hubungkan penjualan, mutasi, pembayaran bertahap, dan rekap WIB. Uji stok tersedia dan penguncian ketika permintaan bersamaan.
- [x] T07. Hubungkan koreksi, pratinjau, revisi, dan unduhan CSV. Uji snapshot publik setelah koreksi internal.
- [x] T08 lokal. Uji portal pada lebar 360 px dan dengan peran anon.
- [ ] T08 situs RW. Uji tautan staging dan pasang menu melalui pemilik hosting RW.
- [ ] T09. Catat build, pengujian, dan hasil verifikasi di `docs/RILIS.md`. Uji jaringan depo, rekonsiliasi fisik, pemulihan, dan penandatanganan memerlukan lingkungan pilot pengurus.
