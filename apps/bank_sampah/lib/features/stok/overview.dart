import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/data.dart';
import '../../app/theme.dart';
import '../../shared/forms.dart';
import '../../shared/ui.dart';
import '../setoran/setoran.dart';

class Overview extends ConsumerStatefulWidget {
  const Overview({
    super.key,
    required this.stock,
    required this.donations,
    required this.sales,
    required this.reports,
  });
  final VoidCallback stock, donations, sales, reports;
  @override
  ConsumerState<Overview> createState() => _OverviewState();
}

class _OverviewState extends ConsumerState<Overview> {
  String month = monthIso(wibNow());
  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(previewProvider(month));
    return PageBody(
      children: [
        PageTitle(
          'Ringkasan operasional',
          'Pantau setoran warga, stok depo, dan penerimaan penjualan.',
          eyebrow: 'DASHBOARD BENDAHARA',
          action: MonthControl(
            period: month,
            onChange: (v) => setState(() => month = v),
          ),
        ),
        const SizedBox(height: 22),
        stats.when(
          loading: () => const Panel(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            ),
          ),
          error: (e, _) => EmptyPanel(
            'Ringkasan belum tersedia',
            errorMessage(e),
            action: TextButton(
              onPressed: () => ref.invalidate(previewProvider(month)),
              child: const Text('Coba lagi'),
            ),
          ),
          data: (value) {
            final a = asData(value['agregat']), material = rows(a['material']);
            final metrics = [
              (
                'Setoran tercatat',
                quantity(a['total_setoran']),
                'Bukti pada periode ini',
                LucideIcons.receiptText,
                widget.donations,
              ),
              (
                'Material disetor',
                quantity(material.length),
                'Jenis material pada periode ini',
                LucideIcons.recycle,
                widget.stock,
              ),
              (
                'Nilai penjualan',
                rupiah(a['nilai_penjualan']),
                'Berdasarkan tanggal serah terima',
                LucideIcons.shoppingBag,
                widget.sales,
              ),
              (
                'Penerimaan',
                rupiah(a['penerimaan']),
                'Pembayaran yang sudah diterima',
                LucideIcons.wallet,
                widget.sales,
              ),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    final cols = box.maxWidth >= 940
                        ? 4
                        : box.maxWidth >= 600
                        ? 2
                        : box.maxWidth >= 315
                        ? 2
                        : 1;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final (label, value, caption, icon, action)
                            in metrics)
                          SizedBox(
                            width: (box.maxWidth - (cols - 1) * 12) / cols,
                            child: Metric(
                              label,
                              value,
                              caption,
                              icon,
                              onTap: action,
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 17),
                LayoutBuilder(
                  builder: (context, box) {
                    final breakdown = VolumePanel(material);
                    final actions = _Operations(
                      stock: widget.stock,
                      sales: widget.sales,
                      reports: widget.reports,
                      donations: widget.donations,
                    );
                    return box.maxWidth >= 750
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 6, child: breakdown),
                              const SizedBox(width: 14),
                              Expanded(flex: 4, child: actions),
                            ],
                          )
                        : Column(
                            children: [
                              breakdown,
                              const SizedBox(height: 12),
                              actions,
                            ],
                          );
                  },
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Setoran terbaru',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: widget.donations,
              child: const Text('Buka buku setoran'),
            ),
          ],
        ),
        const SizedBox(height: 5),
        LoadRows(
          query('buku:setoran', filter: month),
          builder: (data) => data.isEmpty
              ? const EmptyPanel(
                  'Belum ada setoran pada periode ini',
                  'Setoran yang disahkan petugas akan tampil di sini.',
                )
              : ReceiptList(data.take(5).toList()),
        ),
      ],
    );
  }
}

class Metric extends StatelessWidget {
  const Metric(
    this.label,
    this.value,
    this.caption,
    this.icon, {
    super.key,
    this.onTap,
  });
  final String label, value, caption;
  final IconData icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon, size: 37),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 26,
                    letterSpacing: -.75,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                caption,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class VolumePanel extends StatelessWidget {
  const VolumePanel(this.material, {super.key});
  final List<Data> material;
  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Data>>{};
    for (final row in material) {
      groups.putIfAbsent(str(row['satuan']), () => []).add(row);
    }
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Material yang disetor',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 3),
          const Text(
            'Hasil timbang dikelompokkan menurut satuan.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          if (groups.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text('Belum ada hasil timbang untuk periode ini.'),
            ),
          for (final entry in groups.entries) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                StatusPill(entry.key),
                const SizedBox(width: 9),
                const Expanded(child: Divider()),
              ],
            ),
            for (final row in entry.value) ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      str(row['nama']),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    '${quantity(row['jumlah'])} ${entry.key}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ExcludeSemantics(
                child: LinearProgressIndicator(
                  value:
                      (double.tryParse(str(row['jumlah'])) ?? 0) /
                      entry.value.fold<double>(1, (max, r) {
                        final n = double.tryParse(str(r['jumlah'])) ?? 0;
                        return n > max ? n : max;
                      }),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(5),
                  color: forest,
                  backgroundColor: const Color(0xFFE5F2E9),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Operations extends StatelessWidget {
  const _Operations({
    required this.stock,
    required this.sales,
    required this.reports,
    required this.donations,
  });
  final VoidCallback stock, sales, reports, donations;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: forestDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -12,
              bottom: -20,
              child: Icon(
                LucideIcons.recycle,
                color: Color(0xFF265D40),
                size: 102,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconTile(
                  LucideIcons.packageCheck,
                  background: Color(0xFF265D40),
                  color: leaf,
                  size: 40,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Stok depo',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Cocokkan stok tercatat dengan hasil hitung fisik.',
                  style: TextStyle(color: Color(0xFFD2E9DB), fontSize: 12),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: stock,
                  style: FilledButton.styleFrom(
                    backgroundColor: leaf,
                    foregroundColor: forestDark,
                  ),
                  child: const Text('Lihat stok'),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 11),
      Panel(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            EntryTile(
              icon: LucideIcons.wallet,
              title: 'Penjualan & pembayaran',
              subtitle: 'Periksa tagihan pembeli',
              onTap: sales,
            ),
            const Divider(),
            EntryTile(
              icon: LucideIcons.chartNoAxesColumn,
              title: 'Laporan periode',
              subtitle: 'Tinjau, unduh, dan terbitkan',
              onTap: reports,
            ),
          ],
        ),
      ),
    ],
  );
}

class StockPage extends StatelessWidget {
  const StockPage({super.key});
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageTitle(
        'Stok material',
        'Saldo saat ini berdasarkan buku mutasi. Cocokkan dengan hasil hitung fisik.',
      ),
      const SizedBox(height: 16),
      LoadRows(
        query('stok_internal'),
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.isEmpty)
              const EmptyPanel(
                'Belum ada katalog material',
                'Tambahkan material sebelum mencatat stok awal.',
              )
            else ...[
              const SizedBox(height: 3),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: () => openingStock(context, data),
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('Catat stok awal'),
                ),
              ),
              const SizedBox(height: 13),
              Panel(
                padding: const EdgeInsets.all(7),
                child: Column(
                  children: [
                    for (final (i, row) in data.indexed) ...[
                      if (i > 0) const Divider(),
                      EntryTile(
                        icon: LucideIcons.package,
                        title: str(row['nama']),
                        subtitle: row['aktif'] == true ? 'Aktif' : 'Diarsipkan',
                        side: Text(
                          '${quantity(row['jumlah'])} ${row['satuan']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: forest,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );

  Future<void> openingStock(BuildContext context, List<Data> data) async {
    String? material;
    var date = wibNow();
    final qty = TextEditingController(), source = TextEditingController();
    final result = await editTransaction(
      context,
      title: 'Catat stok awal',
      operation: 'catat_stok_awal',
      parts: (context, refresh) => (
        fields: [
          DropdownButtonFormField<String>(
            initialValue: material,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Material'),
            items: [
              for (final row in data)
                DropdownMenuItem(
                  value: str(row['material_id']),
                  child: Text(str(row['nama'])),
                ),
            ],
            validator: requiredText,
            onChanged: (id) {
              material = id;
              refresh();
            },
          ),
          const SizedBox(height: 12),
          field(
            'Jumlah hasil hitung',
            qty,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            validate: (v) {
              final item = data
                  .where((r) => r['material_id'] == material)
                  .firstOrNull;
              return normalizeQuantity(
                        str(v),
                        item?['presisi'] as int? ?? 3,
                        allowZero: true,
                      ) ==
                      null
                  ? 'Isi kuantitas sesuai presisi.'
                  : null;
            },
          ),
          const SizedBox(height: 12),
          WibPicker(
            date: date,
            time: null,
            onDate: (v) {
              date = v;
              refresh();
            },
            onTime: null,
          ),
          const SizedBox(height: 12),
          field('Sumber hitung fisik', source, maxLength: 300),
        ],
        values: () => {
          'tanggal': jakartaWire(date),
          'material': material,
          'kuantitas': qty.text.trim().replaceAll(',', '.'),
          'sumber': source.text.trim(),
        },
        dispose: () {
          qty.dispose();
          source.dispose();
        },
      ),
    );
    if (context.mounted && result != null) {
      toast(context, 'Stok awal tercatat.');
    }
  }
}
