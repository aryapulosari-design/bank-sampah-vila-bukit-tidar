
# Bank Sampah Klasik

Layanan warga, petugas timbang, dan bendahara Vila Bukit Tidar, RW XI Kelurahan Merjosari. [Blueprint](BLUEPRINT.md) memuat aturan operasional dan kriteria penerimaan.

## Jalankan simulasi

**Flutter.** Gunakan Flutter 3.47.2 dari kanal stable, lalu jalankan perintah berikut dari `apps/bank_sampah`.

```powershell
flutter pub get
flutter run -d edge
```

Untuk Android, jalankan `flutter run --flavor demo -d <id-perangkat>` dari direktori yang sama. Pilih peran Bendahara, Petugas timbang, atau Warga. Hasil simulasi tersedia ketika berganti peran dalam aplikasi yang sama. Saat proses aplikasi ditutup, simulasi kembali ke data awal.

**Portal warga.** Dari direktori repositori, layani folder `apps/portal` dengan server statis, misalnya `python -m http.server 8210 --directory apps/portal`. Buka `http://localhost:8210`. Portal demo menampilkan contoh jadwal, katalog, hasil kegiatan, dan berita.

## Coba satu siklus

1. Pilih **Petugas timbang**. Cari `Ani`, pilih RT 10 dan nomor `KL-001`, lalu isi 2,5 kg kardus. Periksa dan simpan setoran.
2. Masuk sebagai **Warga** dari pemilih peran. Buka **Riwayat** dan pilih bukti terbaru.
3. Buka **Bendahara**, lalu **Stok material**. Catat penjualan dan pembayaran, atau buka tagihan contoh untuk mencoba pembayaran sebagian.
4. Buka **Laporan** untuk meninjau rekap periode dan mengunduh CSV. Penerbitan di simulasi muncul di ringkasan kolektif akun warga dalam aplikasi. Portal HTML demo memakai contoh data sendiri. Pada staging dan produksi, portal membaca laporan terbit dari Supabase yang sama.

## Dokumentasi

- [Indeks dokumentasi](docs/README.md)
- [Keputusan lapangan dan implementasi](docs/PERUBAHAN.md)
- [Setup, pengujian, dan rilis](docs/RILIS.md)
