import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/data.dart';
import '../../shared/forms.dart';
import '../../shared/ui.dart';
import '../../shared/jenis_rekap.dart';
import '../setoran/setoran.dart';

class ContentPage extends StatefulWidget {
  const ContentPage({super.key});
  @override
  State<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends State<ContentPage> {
  String choice = 'jadwal';
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageTitle(
        'Jadwal & berita',
        'Bendahara memasukkan jadwal. Pilih Terjadwal agar warga dapat melihatnya. Draf hanya terlihat oleh bendahara.',
      ),
      const SizedBox(height: 13),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (key, name) in [
            ('jadwal', 'Jadwal timbang'),
            ('berita', 'Tautan berita'),
          ])
            ChoiceChip(
              label: Text(name),
              selected: choice == key,
              onSelected: (_) => setState(() => choice = key),
            ),
        ],
      ),
      const SizedBox(height: 12),
      ContentList(key: ValueKey(choice), kind: choice),
    ],
  );
}

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});
  @override
  Widget build(BuildContext context) => const PageBody(
    children: [
      PageTitle(
        'Katalog material',
        'Bendahara menetapkan harga setor per satuan. Ketuk material untuk mengaktifkannya, lalu pilih Atur harga. Harga jual ke pembeli dicatat di Penjualan.',
      ),
      SizedBox(height: 14),
      JenisRekap(),
      SizedBox(height: 14),
      ContentList(kind: 'material'),
    ],
  );
}

class ContentList extends StatefulWidget {
  const ContentList({super.key, required this.kind});
  final String kind;
  @override
  State<ContentList> createState() => _ContentListState();
}

class _ContentListState extends State<ContentList> {
  int start = 0;
  String get kind => widget.kind;
  String get label => switch (kind) {
    'jadwal' => 'jadwal',
    'berita' => 'berita',
    _ => 'material',
  };
  IconData get icon => switch (kind) {
    'jadwal' => LucideIcons.calendarDays,
    'berita' => LucideIcons.newspaper,
    _ => LucideIcons.recycle,
  };
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => edit(context, null),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: Text('Tambah $label'),
        ),
      ),
      const SizedBox(height: 10),
      LoadRows(
        query('buku:$kind', start: start),
        builder: (items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (items.isEmpty)
              EmptyPanel(
                'Belum ada $label',
                'Gunakan tombol Tambah $label untuk mengisi daftar.',
                icon: icon,
              )
            else
              Panel(
                padding: const EdgeInsets.all(6),
                child: Column(
                  children: [
                    for (final (i, row) in items.indexed) ...[
                      if (i > 0) const Divider(),
                      EntryTile(
                        icon: icon,
                        title: str(
                          row[kind == 'jadwal'
                              ? 'lokasi'
                              : kind == 'berita'
                              ? 'judul'
                              : 'nama'],
                        ),
                        subtitle: switch (kind) {
                          'jadwal' =>
                            '${dateLabel(row['mulai'], withTime: true)} · ${statusLabel(row['status'])}',
                          'berita' =>
                            '${dateLabel(row['tanggal'])} · ${row['terbit'] == true ? 'Terbit' : 'Draf'}',
                          _ =>
                            '${row['satuan']} · ${row['presisi']} desimal · ${row['aktif'] == true ? 'Diterima' : 'Diarsipkan'}',
                        },
                        onTap: () => edit(context, row),
                      ),
                      if (kind == 'material' && row['aktif'] == true)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(hargaLabel(row)),
                              TextButton.icon(
                                onPressed: () => editPrice(context, row),
                                icon: const Icon(Icons.sell_outlined, size: 16),
                                label: const Text('Atur harga'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            if (kind != 'material')
              Paging(
                start: start,
                count: items.length,
                change: (v) => setState(() => start = v),
              ),
          ],
        ),
      ),
    ],
  );
  Future<void> editPrice(BuildContext context, Data row) async {
    final price = TextEditingController(text: str(row['harga_setor']));
    final result = await editTransaction(
      context,
      title: 'Harga setor • ${row['nama']}',
      operation: 'simpan_harga',
      parts: (context, refresh) => (
        fields: [
          field(
            'Rupiah per ${row['satuan']}',
            price,
            keyboard: TextInputType.number,
            hint: 'Angka tanpa titik',
            validate: (v) {
              final amount = int.tryParse(str(v).trim()) ?? 0;
              return amount < 1 || amount > 10000000
                  ? 'Isi Rp1 sampai Rp10.000.000.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'Berlaku untuk setoran baru. Bukti lama tetap memakai harga saat ditimbang.',
          ),
        ],
        values: () => {
          'material': row['id'],
          'harga': int.parse(price.text.trim()),
        },
        dispose: price.dispose,
      ),
    );
    if (context.mounted && result != null) {
      toast(context, 'Harga setor tersimpan.');
    }
  }

  Future<void> edit(BuildContext context, Data? row) async {
    final first = TextEditingController(
      text: str(
        row?[kind == 'jadwal'
            ? 'lokasi'
            : kind == 'berita'
            ? 'judul'
            : 'nama'],
      ),
    );
    final second = TextEditingController(
      text: str(
        row?[kind == 'jadwal'
            ? 'kontak_resmi'
            : kind == 'berita'
            ? 'url'
            : 'satuan'],
      ),
    );
    var date =
            wibDate(row?[kind == 'jadwal' ? 'mulai' : 'tanggal']) ?? wibNow(),
        time = TimeOfDay.fromDateTime(date);
    var status = str(row?['status'] ?? 'draf'),
        precision = row?['presisi'] as int? ?? 3;
    var enabled =
        (row?[kind == 'berita' ? 'terbit' : 'aktif'] as bool?) ??
        (kind == 'material');
    final result = await editTransaction(
      context,
      title: '${row == null ? 'Tambah' : 'Edit'} $label',
      operation: 'simpan_$kind',
      parts: (context, refresh) => (
        fields: [
          field(
            kind == 'jadwal'
                ? 'Lokasi timbang'
                : kind == 'berita'
                ? 'Judul berita'
                : 'Nama material',
            first,
            maxLength: kind == 'material' ? 80 : 180,
          ),
          const SizedBox(height: 8),
          field(
            kind == 'jadwal'
                ? 'Kontak resmi (opsional)'
                : kind == 'berita'
                ? 'Tautan situs RW'
                : 'Satuan',
            second,
            hint: kind == 'jadwal' ? 'Nama atau nomor pengurus' : null,
            maxLength: kind == 'jadwal'
                ? 150
                : kind == 'berita'
                ? 400
                : 20,
            validate: (v) {
              if (kind == 'jadwal') {
                return RegExp(
                      r'^(?:(?:jam|pukul)\s*)?\d{1,2}[.:]\d{2}(?:\s*wib)?$',
                      caseSensitive: false,
                    ).hasMatch(str(v).trim())
                    ? 'Atur jam di tombol WIB di bawah.'
                    : null;
              }
              if (kind == 'berita') {
                final u = Uri.tryParse(str(v).trim());
                if (u?.scheme != 'https' ||
                    u?.host != 'rw11merjosari.org' ||
                    u!.path == '/' ||
                    u.path.isEmpty) {
                  return 'Gunakan tautan HTTPS artikel dari rw11merjosari.org.';
                }
              }
              return requiredText(v);
            },
          ),
          const SizedBox(height: 8),
          if (kind != 'material') ...[
            if (kind == 'jadwal')
              const Text(
                'Ketuk tanggal dan jam WIB untuk mengatur waktu timbang.',
              ),
            WibPicker(
              date: date,
              time: kind == 'jadwal' ? time : null,
              onDate: (d) {
                date = d;
                refresh();
              },
              onTime: (t) {
                time = t;
                refresh();
              },
            ),
            const SizedBox(height: 10),
          ],
          if (kind == 'jadwal')
            DropdownButtonFormField<String>(
              initialValue: status,
              decoration: const InputDecoration(labelText: 'Status jadwal'),
              items: [
                for (final s in ['draf', 'terjadwal', 'ditunda', 'selesai'])
                  DropdownMenuItem(value: s, child: Text(statusLabel(s))),
              ],
              onChanged: (s) {
                if (s != null) {
                  status = s;
                  refresh();
                }
              },
            ),
          if (kind == 'material')
            DropdownButtonFormField<int>(
              initialValue: precision,
              decoration: const InputDecoration(
                labelText: 'Presisi hasil timbang',
              ),
              items: [
                for (final n in [0, 1, 2, 3])
                  DropdownMenuItem(value: n, child: Text('$n desimal')),
              ],
              onChanged: (n) {
                if (n != null) {
                  precision = n;
                  refresh();
                }
              },
            ),
          if (kind != 'jadwal')
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: enabled,
              title: Text(
                kind == 'berita'
                    ? 'Tampilkan di portal'
                    : 'Terima material ini',
              ),
              onChanged: (b) {
                enabled = b;
                refresh();
              },
            ),
        ],
        values: () => {
          'id': row?['id'],
          ...switch (kind) {
            'jadwal' => {
              'lokasi': first.text.trim(),
              'kontak_resmi': second.text.trim(),
              'mulai': jakartaWire(date, time.hour, time.minute),
              'status': status,
            },
            'berita' => {
              'judul': first.text.trim(),
              'url': second.text.trim(),
              'tanggal': dateIso(date),
              'terbit': enabled,
            },
            _ => {
              'nama': first.text.trim(),
              'satuan': second.text.trim(),
              'presisi': precision,
              'aktif': enabled,
            },
          },
        },
        dispose: () {
          first.dispose();
          second.dispose();
        },
      ),
    );
    if (context.mounted && result != null) {
      toast(context, 'Perubahan $label tersimpan.');
    }
  }
}
