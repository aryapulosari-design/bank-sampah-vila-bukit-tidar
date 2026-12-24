import 'package:flutter/material.dart';

import '../app/jenis_rw.dart';
import '../app/theme.dart';

class JenisRekap extends StatelessWidget {
  const JenisRekap({super.key});

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: mint,
    child: ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      leading: const Icon(Icons.recycling, color: forest),
      title: Text(
        '${jenisRekapOktober.length} jenis sampah RW 11',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      subtitle: const Text(
        'Rekap 27 Oktober 2026',
        style: TextStyle(fontSize: 12),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      children: [
        for (final (index, name) in jenisRekapOktober.values.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text(
                    (index + 1).toString().padLeft(2, '0'),
                    style: const TextStyle(color: muted),
                  ),
                ),
                Expanded(child: Text(name)),
                const Text('kg', style: TextStyle(color: muted)),
              ],
            ),
          ),
        const Divider(),
        const Text(
          'Daftar mengikuti lembar rekap. Ejaan “Botol / Bodong” perlu dikonfirmasi. Tanyakan harga dan jenis yang diterima saat ini kepada petugas.',
          style: TextStyle(color: muted, fontSize: 12, height: 1.5),
        ),
      ],
    ),
  );
}
