import 'package:flutter/material.dart';

import '../app/theme.dart';

class PanduanPeran extends StatelessWidget {
  const PanduanPeran({super.key});
  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: const EdgeInsets.symmetric(horizontal: 12),
    leading: const Icon(Icons.groups_outlined, color: forest),
    title: const Text(
      'Panduan peran',
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    subtitle: const Text(
      'Siapa mencatat dan siapa memeriksa?',
      style: TextStyle(fontSize: 12),
    ),
    childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (title, body) in const [
        (
          'Warga • pemilik setoran',
          'Buka Jadwal, bawa sampah terpilah dan sebutkan nomor anggota. Setelah ditimbang, cocokkan jenis dan berat di Riwayat. Jika salah, tunjukkan nomor bukti kepada petugas. Warga tidak dapat mengubah timbangan.',
        ),
        (
          'Petugas timbang • pencatat',
          'Buka Setoran, pilih sesi yang ditugaskan dan pastikan identitas penyetor. Pilih jenis, cek harga dari bendahara, lalu masukkan berat bersih. Periksa ulang, simpan, lalu bagikan bukti. Jika keliru, buka Buku sesi dan ajukan koreksi beserta alasan.',
        ),
        (
          'Bendahara • pemeriksa',
          'Atur harga setor di Katalog material dan umumkan waktu timbang di Jadwal & berita. Bukti dari petugas masuk ke Buku setoran. Cocokkan dengan Stok material. Tinjau pengajuan di Koreksi. Catat penyerahan ke pembeli dan pembayaran di Penjualan, lalu cocokkan dengan Laporan. Menu ini juga memuat katalog, jadwal dan berita.',
        ),
      ]) ...[
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(color: forest, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(body, style: const TextStyle(fontSize: 13, height: 1.5)),
      ],
      const Divider(height: 24),
      const Text(
        'Pengurus menghubungkan akun dengan peran RW. Latihan terpisah dari buku RW. Setelah masuk, buka Latihan di menu untuk berlatih dengan data pribadi di Supabase.',
        style: TextStyle(fontSize: 12, color: muted, height: 1.5),
      ),
    ],
  );
}
