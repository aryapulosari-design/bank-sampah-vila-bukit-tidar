
# Keputusan pengembangan dan validasi lapangan

| ID | Asumsi prototipe | Yang perlu dikonfirmasi pengurus |
|---|---|---|
| D-01 | Setoran perorangan terhubung ke nomor anggota. Setoran kolektif mencatat RT asal. | Titik pencatatan nama dan berat tiap rumah. Bawa satu catatan timbang yang sudah disamarkan. |
| D-02 | Setoran, penyerahan barang, dan penerimaan uang dipisahkan. Publikasi memakai istilah penerimaan penjualan. | Kepemilikan hasil, cara penetapan harga, dan bukti pembayaran yang diterima. |
| D-03 | Staging memakai akun email dan kata sandi yang dibuat pengurus, kemudian akun dihubungkan ke profil atau anggota. | Identitas yang dipakai, mekanisme undangan sekali pakai, cara verifikasi anggota lama, dan alur pemulihan. |
| D-04 | Katalog sintetis memakai kg dan liter. Petugas menyimpan satu draf lokal dan transaksi menunggu konfirmasi server. | Satuan aktual, presisi timbangan, perangkat, dan kualitas koneksi depo. |
| D-05 | Dashboard dan portal dibangun untuk dua proyek hosting, dengan backend yang sama per lingkungan. | Pemilik proyek, URL, kontak publik, pemasangan menu pada situs RW, dan penerbit yang diberi kewenangan. |

Periode laporan memakai Asia/Jakarta. Penjualan dihitung menurut waktu serah terima. Penerimaan mengikuti waktu bayar. Harga disimpan per baris dan hasil perkalian dibulatkan ke rupiah per baris. Katalog mempertahankan satuan material terdahulu. Koreksi pilot memperbarui jumlah pada baris bukti yang sama dan menyimpan catatan awal, pengusul, pemeriksa, alasan, dan waktu. Laporan publik menyimpan salinan agregat per revisi.

## Desain

Eco Green Modern memakai Plus Jakarta Sans, warna utama `#14532D`, permukaan putih, latar `#F8FAFC`, dan sudut 12–16 px. Navigasi admin memakai sidebar pada laptop dan drawer pada HP. Warga dan petugas memakai navigasi bawah. Grafik volume menampilkan satuan terpisah dan angka dapat dibaca tanpa melihat warna.

UI UX Pro Max memberi pola grid, hierarki visual, fokus keyboard, umpan balik validasi, dan tata letak responsif. Palet dan font berasal dari bagian desain [referensi UI](desain/referensi-ui.txt).

Foto ilustrasi portal dibuat dengan ImageGen bawaan dan disimpan sebagai [depo.webp](../apps/portal/assets/depo.webp). Prompt meminta foto dokumenter editorial tangan relawan memilah botol PET dan kardus bersih di keranjang hijau, berlatar depo terbuka di Malang dengan cahaya pagi, tanpa tulisan atau logo.
