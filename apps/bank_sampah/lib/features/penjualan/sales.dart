import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/data.dart';
import '../../app/rust_core.dart';
import '../../app/theme.dart';
import '../../shared/forms.dart';
import '../../shared/ui.dart';
import '../setoran/setoran.dart';

class SalesPage extends StatefulWidget {
  const SalesPage({super.key});
  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  int start = 0;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      const PageTitle(
        'Penjualan & pembayaran',
        'Catat penyerahan material dan penerimaan pembayaran pembeli.',
      ),
      const SizedBox(height: 14),
      LoadRows(
        query('buku:material'),
        builder: (items) => Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: items.isEmpty ? null : () => createSale(context, items),
            icon: const Icon(LucideIcons.plus, size: 17),
            label: const Text('Catat penjualan'),
          ),
        ),
      ),
      const SizedBox(height: 12),
      LoadRows(
        query('buku:penjualan', start: start),
        builder: (sales) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sales.isEmpty)
              const EmptyPanel(
                'Belum ada penjualan',
                'Penyerahan material ke pembeli akan tercatat di sini.',
              ),
            for (final sale in sales) ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 14,
                      runSpacing: 7,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const IconTile(LucideIcons.shoppingBag),
                        Text(
                          str(sale['pembeli']),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        StatusPill(
                          statusLabel(sale['status']),
                          tone: str(sale['status']),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      dateLabel(sale['diserahkan'], withTime: true),
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 13),
                    Wrap(
                      spacing: 22,
                      runSpacing: 10,
                      children: [
                        amount('Nilai jual', sale['nilai_jual']),
                        amount('Diterima', sale['diterima']),
                        amount('Sisa tagihan', sale['sisa_tagihan']),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => saleDetails(context, sale),
                          child: const Text('Lihat rincian'),
                        ),
                        if (sale['status'] != 'lunas')
                          FilledButton(
                            onPressed: () => recordPayment(context, sale),
                            child: const Text('Catat pembayaran'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Paging(
              start: start,
              count: sales.length,
              change: (v) => setState(() => start = v),
            ),
          ],
        ),
      ),
    ],
  );

  Widget amount(String label, dynamic value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: muted, fontSize: 12)),
      Text(
        rupiah(value),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ],
  );

  void saleDetails(BuildContext context, Data sale) => showDialog<void>(
    context: context,
    useRootNavigator: false,
    builder: (context) => AlertDialog(
      title: Text(str(sale['pembeli'])),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Material terjual',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final row in rows(sale['baris']))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(str(row['material'])),
                  subtitle: Text(
                    '${quantity(row['jumlah'])} ${row['satuan']} × ${rupiah(row['harga_rp'])}',
                  ),
                  trailing: Text(rupiah(row['nilai_rp'])),
                ),
              const Divider(),
              const SizedBox(height: 10),
              Text(
                'Pembayaran',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (rows(sale['pembayaran']).isEmpty)
                const Text('Belum ada pembayaran.'),
              for (final row in rows(sale['pembayaran']))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(rupiah(row['nominal_rp'])),
                  subtitle: Text(
                    '${dateLabel(row['diterima'], withTime: true)} · ${row['referensi']}',
                  ),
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
      ],
    ),
  );

  Future<void> createSale(BuildContext context, List<Data> catalog) async {
    final buyer = TextEditingController(), entries = [MaterialEntry()];
    var date = wibNow(), time = TimeOfDay.fromDateTime(date);
    final result = await editTransaction(
      context,
      title: 'Catat penjualan',
      operation: 'catat_penjualan',
      parts: (context, refresh) => (
        fields: [
          field('Nama pembeli', buyer, maxLength: 160),
          const SizedBox(height: 8),
          WibPicker(
            date: date,
            time: time,
            onDate: (v) {
              date = v;
              refresh();
            },
            onTime: (v) {
              time = v;
              refresh();
            },
          ),
          const SizedBox(height: 13),
          MaterialInputs(
            entries: entries,
            catalog: catalog,
            onChange: refresh,
            selling: true,
          ),
        ],
        values: () => {
          'pembeli': buyer.text.trim(),
          'waktu': jakartaWire(date, time.hour, time.minute),
          'baris': entries.map((e) => e.toJson()).toList(),
        },
        dispose: () {
          buyer.dispose();
          for (final e in entries) {
            e.dispose();
          }
        },
      ),
    );
    if (context.mounted && result != null) {
      toast(context, 'Penjualan tercatat dan stok diperbarui.');
    }
  }

  Future<void> recordPayment(BuildContext context, Data sale) async {
    final nominal = TextEditingController(),
        reference = TextEditingController();
    var date = wibNow(), time = TimeOfDay.fromDateTime(date);
    final result = await editTransaction(
      context,
      title: 'Catat pembayaran',
      operation: 'catat_pembayaran',
      parts: (context, refresh) => (
        fields: [
          FeedbackLine(
            'Sisa tagihan ${sale['pembeli']} adalah ${rupiah(sale['sisa_tagihan'])}.',
          ),
          const SizedBox(height: 12),
          field(
            'Nominal diterima',
            nominal,
            keyboard: TextInputType.number,
            suffix: 'Rp',
            validate: (value) {
              final error = positiveMoney(value);
              if (error != null) return error;
              return rustCore<bool>('payment_fits', {
                    'value': value,
                    'remaining': str(sale['sisa_tagihan']),
                  })
                  ? null
                  : 'Nominal melebihi sisa tagihan.';
            },
          ),
          const SizedBox(height: 12),
          WibPicker(
            date: date,
            time: time,
            onDate: (v) {
              date = v;
              refresh();
            },
            onTime: (v) {
              time = v;
              refresh();
            },
          ),
          const SizedBox(height: 12),
          field('Referensi bukti bayar', reference, maxLength: 160),
        ],
        values: () => {
          'penjualan': sale['id'],
          'waktu': jakartaWire(date, time.hour, time.minute),
          'nominal': nominal.text.trim(),
          'referensi': reference.text.trim(),
        },
        dispose: () {
          nominal.dispose();
          reference.dispose();
        },
      ),
    );
    if (context.mounted && result != null) {
      toast(context, 'Pembayaran tercatat.');
    }
  }
}
