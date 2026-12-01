import 'dart:convert';
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/data.dart';
import '../../app/theme.dart';
import '../../shared/forms.dart';
import '../../shared/ui.dart';
import '../setoran/setoran.dart';
import '../stok/overview.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  String month = monthIso(wibNow());
  int start = 0;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      PageTitle(
        'Laporan periode',
        'Rekonsiliasi stok dan penerimaan sebelum menerbitkan rekap warga.',
        action: MonthControl(
          period: month,
          onChange: (v) => setState(() => month = v),
        ),
      ),
      const SizedBox(height: 16),
      ref
          .watch(previewProvider(month))
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => EmptyPanel(
              'Pratinjau belum tersedia',
              errorMessage(e),
              action: TextButton(
                onPressed: () => ref.invalidate(previewProvider(month)),
                child: const Text('Coba lagi'),
              ),
            ),
            data: (preview) {
              final a = asData(preview['agregat']);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pratinjau ${monthLabel(month)}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${a['total_setoran']} setoran · Nilai jual ${rupiah(a['nilai_penjualan'])} · Penerimaan ${rupiah(a['penerimaan'])}',
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 9,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => publish(context, preview),
                              icon: const Icon(LucideIcons.send, size: 16),
                              label: Text(
                                (preview['revisi'] as int) > 1
                                    ? 'Terbitkan revisi'
                                    : 'Terbitkan laporan',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => download(context, preview),
                              icon: const Icon(LucideIcons.download, size: 16),
                              label: const Text('Unduh CSV'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  VolumePanel(rows(a['material'])),
                  const SizedBox(height: 12),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rekonsiliasi stok',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        if (rows(a['stok']).isEmpty)
                          const Text('Belum ada mutasi pada periode ini.'),
                        for (final r in rows(a['stok']))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Text(
                              '${r['nama']} · Awal ${quantity(r['awal'])} ${r['satuan']} · Akhir ${quantity(r['akhir'])} ${r['satuan']}',
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
      const SizedBox(height: 18),
      Text('Arsip publikasi', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 9),
      LoadRows(
        query('buku:laporan', start: start),
        builder: (reports) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (reports.isEmpty)
              const EmptyPanel(
                'Belum ada laporan terbit',
                'Laporan terbit dan setiap revisinya tersimpan di sini.',
              ),
            for (final row in reports)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  padding: const EdgeInsets.all(5),
                  child: EntryTile(
                    icon: LucideIcons.fileText,
                    title:
                        '${monthLabel(row['periode'])} · Revisi ${row['revisi']}',
                    subtitle:
                        '${dateLabel(row['terbit'])} · ${row['penerbit']}${row['alasan_revisi'] == null ? '' : '\n${row['alasan_revisi']}'}',
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(
                          '${monthLabel(row['periode'])} · Revisi ${row['revisi']}',
                        ),
                        content: SizedBox(
                          width: 500,
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${asData(row['agregat'])['total_setoran']} setoran',
                                ),
                                Text(
                                  'Nilai penjualan ${rupiah(asData(row['agregat'])['nilai_penjualan'])}',
                                ),
                                Text(
                                  'Penerimaan ${rupiah(asData(row['agregat'])['penerimaan'])}',
                                ),
                                const SizedBox(height: 12),
                                VolumePanel(
                                  rows(asData(row['agregat'])['material']),
                                ),
                              ],
                            ),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Tutup'),
                          ),
                          OutlinedButton(
                            onPressed: () => download(context, row),
                            child: const Text('Unduh CSV'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Paging(
              start: start,
              count: reports.length,
              change: (v) => setState(() => start = v),
            ),
          ],
        ),
      ),
    ],
  );

  Future<void> publish(BuildContext context, Data preview) async {
    final reason = TextEditingController(), revision = preview['revisi'] as int;
    final result = await editTransaction(
      context,
      title: revision > 1 ? 'Terbitkan revisi' : 'Terbitkan laporan',
      operation: 'terbitkan_laporan',
      submit: 'Terbitkan',
      parts: (context, refresh) => (
        fields: [
          Text(
            'Ringkasan ${monthLabel(preview['periode'])} revisi $revision akan tampil di portal warga.',
          ),
          if (revision > 1) ...[
            const SizedBox(height: 10),
            field('Alasan revisi', reason, lines: 2, maxLength: 500),
          ],
        ],
        values: () => {
          'periode': preview['periode'],
          'versi': preview['versi'],
          'alasan': revision > 1 ? reason.text.trim() : null,
        },
        dispose: reason.dispose,
      ),
    );
    if (context.mounted && result != null) {
      toast(context, 'Laporan sudah terbit.');
    }
  }

  Future<void> download(BuildContext context, Data preview) async {
    final a = asData(preview['agregat']);
    final report = <List<dynamic>>[
      ['Periode', preview['periode']],
      ['Total setoran', a['total_setoran']],
      ['Nilai penjualan (Rp)', a['nilai_penjualan']],
      ['Penerimaan (Rp)', a['penerimaan']],
      ['Material', 'Satuan', 'Setoran'],
      for (final r in rows(a['material']))
        [r['nama'], r['satuan'], r['jumlah']],
      if (a['stok'] != null) ...[
        ['Material', 'Satuan', 'Stok awal periode', 'Stok akhir periode'],
        for (final r in rows(a['stok']))
          [r['nama'], r['satuan'], r['awal'], r['akhir']],
      ],
    ];
    String cell(dynamic raw) {
      final value = str(raw);
      final safe =
          RegExp(r'^\s*[=+@-]').hasMatch(value) &&
              !RegExp(r'^-\d+(\.\d+)?$').hasMatch(value)
          ? "'$value"
          : value;
      return '"${safe.replaceAll('"', '""')}"';
    }

    final csv =
        '\uFEFF${report.map((r) => r.map(cell).join(',')).join('\r\n')}\r\n';
    try {
      await FileSaver.instance.saveFile(
        name: 'rekap-${preview['periode']}',
        bytes: Uint8List.fromList(utf8.encode(csv)),
        fileExtension: 'csv',
        mimeType: MimeType.csv,
      );
      if (context.mounted) toast(context, 'Rekap CSV tersimpan.');
    } catch (_) {
      if (context.mounted) {
        toast(context, 'CSV belum bisa disimpan di perangkat ini.');
      }
    }
  }
}

class CorrectionsPage extends StatefulWidget {
  const CorrectionsPage({super.key});
  @override
  State<CorrectionsPage> createState() => _CorrectionsPageState();
}

class _CorrectionsPageState extends State<CorrectionsPage> {
  int start = 0;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageTitle(
        'Koreksi setoran',
        'Periksa usulan, alasan, dan catatan asal sebelum mengambil keputusan.',
      ),
      const SizedBox(height: 14),
      LoadRows(
        query('buku:koreksi', start: start),
        builder: (items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (items.isEmpty)
              const EmptyPanel(
                'Belum ada pengajuan',
                'Koreksi yang diajukan petugas akan tampil di sini.',
              ),
            for (final c in items) ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          str(c['nomor_bukti']),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        StatusPill(
                          statusLabel(c['status']),
                          tone: str(c['status']),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${c['pengusul']} · ${dateLabel(c['waktu'], withTime: true)}',
                    ),
                    Text(
                      str(c['alasan']),
                      style: const TextStyle(color: muted),
                    ),
                    for (final update in rows(c['usulan']))
                      Builder(
                        builder: (context) {
                          final before = rows(
                            c['sebelum'],
                          ).firstWhere((x) => x['id'] == update['detail_id']);
                          return Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(
                              '${before['material']}: ${quantity(before['jumlah'])} ${before['satuan']} → ${quantity(update['jumlah'])} ${before['satuan']}',
                            ),
                          );
                        },
                      ),
                    if (c['pemeriksa'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          '${c['pemeriksa']} · ${dateLabel(c['diperiksa'], withTime: true)}\n${c['alasan_keputusan']}',
                        ),
                      ),
                    if (c['status'] == 'menunggu') ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: () => decide(context, c, true),
                            child: const Text('Setujui koreksi'),
                          ),
                          OutlinedButton(
                            onPressed: () => decide(context, c, false),
                            child: const Text('Tolak'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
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

  Future<void> decide(
    BuildContext context,
    Data correction,
    bool approve,
  ) async {
    final why = TextEditingController();
    final result = await editTransaction(
      context,
      title: approve ? 'Setujui koreksi' : 'Tolak koreksi',
      operation: 'putuskan_koreksi',
      parts: (context, refresh) => (
        fields: [field('Alasan keputusan', why, lines: 3, maxLength: 500)],
        values: () => {
          'id': correction['id'],
          'setujui': approve,
          'alasan': why.text.trim(),
        },
        dispose: why.dispose,
      ),
    );
    if (context.mounted && result != null) {
      toast(context, approve ? 'Koreksi disetujui.' : 'Koreksi ditolak.');
    }
  }
}
