import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../app/data.dart';
import '../../app/theme.dart';
import '../../shared/forms.dart';
import '../../shared/ui.dart';

class DepositPage extends ConsumerStatefulWidget {
  const DepositPage(this.profile, {super.key});
  final Data profile;
  @override
  ConsumerState<DepositPage> createState() => _DepositPageState();
}

class _DepositPageState extends ConsumerState<DepositPage> {
  final form = GlobalKey<FormState>();
  final search = TextEditingController();
  final entries = [MaterialEntry()];
  String key = const Uuid().v4();
  String kind = 'perorangan';
  String? session, rt, message;
  Data? member, receipt, pending;
  List<Data> matches = [];
  bool busy = false, searching = false, searched = false, restoring = true;
  int searchRevision = 0;
  List<Data> get sessions => rows(widget.profile['sesi']);
  String get owner => str(widget.profile['id']);
  BankStore get store => ref.read(storeProvider);

  @override
  void initState() {
    super.initState();
    session = str(sessions.firstOrNull?['id']);
    restore();
  }

  Future<void> restore() async {
    try {
      if (store.demo) return;
      final saved = await loadDraft(owner);
      if (!mounted || saved == null) return;
      setState(() {
        key = str(saved['kunci']);
        kind = str(saved['asal']);
        session = str(saved['sesi']);
        rt = saved['rt'] as String?;
        member = saved['pilihan'] == null ? null : asData(saved['pilihan']);
        entries.first.dispose();
        entries
          ..clear()
          ..addAll(
            rows(saved['baris']).map(
              (r) => MaterialEntry(r['material'] as String?, str(r['jumlah'])),
            ),
          );
        if (entries.isEmpty) entries.add(MaterialEntry());
        pending = saved['permintaan'] == null
            ? null
            : asData(saved['permintaan']);
      });
      if (pending != null) {
        final existing = await store.rpc('status_permintaan', {'kunci': key});
        if (existing != null && mounted) await finish(asData(existing));
      }
    } catch (e) {
      if (mounted) setState(() => message = errorMessage(e));
    } finally {
      if (mounted) setState(() => restoring = false);
    }
  }

  Future<void> findMember() async {
    if (search.text.trim().length < 2 || session == null) return;
    final revision = ++searchRevision;
    setState(() {
      searching = true;
      searched = true;
      matches = [];
      message = null;
    });
    try {
      final result = rows(
        await store.rpc('cari_anggota', {
          'teks': search.text.trim(),
          'sesi': session,
        }),
      );
      if (mounted && revision == searchRevision) {
        setState(() => matches = result);
      }
    } catch (e) {
      if (mounted && revision == searchRevision) {
        setState(() => message = errorMessage(e));
      }
    } finally {
      if (mounted && revision == searchRevision) {
        setState(() => searching = false);
      }
    }
  }

  Data draft() => {
    'kunci': key,
    'asal': kind,
    'sesi': session,
    'rt': rt,
    'pilihan': member,
    'baris': entries.map((e) => e.toJson()).toList(),
    'permintaan': pending,
  };

  Future<void> keepDraft() async {
    if (store.demo) {
      toast(context, 'Draf simulasi tersedia selama layar ini dibuka.');
      return;
    }
    try {
      await saveDraft(owner, draft());
      if (mounted) toast(context, 'Draf disimpan di perangkat.');
    } catch (e) {
      if (mounted) {
        setState(() => message = 'Draf gagal disimpan di perangkat.');
      }
    }
  }

  Future<void> finish(Data result) async {
    if (!mounted) return;
    final isDemo = store.demo;
    setState(() {
      receipt = result;
      pending = null;
      busy = false;
      message = null;
    });
    ref.invalidate(readProvider);
    ref.invalidate(previewProvider);
    if (!isDemo) {
      try {
        await clearDraft(owner);
      } catch (_) {
        if (mounted) {
          toast(context, 'Bukti sudah sah. Salinan draf belum terhapus.');
        }
      }
    }
  }

  Future<void> submit(List<Data> catalog) async {
    if (busy || pending != null) return;
    if (!(form.currentState?.validate() ?? false) ||
        (kind == 'perorangan' ? member == null : rt == null) ||
        !sessions.any((s) => s['id'] == session)) {
      setState(
        () => message =
            'Periksa sesi, asal setoran, dan jumlah pada setiap material.',
      );
      return;
    }
    final approved = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Periksa setoran'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kind == 'perorangan'
                    ? '${member!['nama']} · RT ${member!['rt']} · ${member!['nomor']}'
                    : 'Kolektif RT ${rows(widget.profile['rt_list']).firstWhere((r) => r['id'] == rt)['nomor']}',
              ),
              const SizedBox(height: 10),
              for (final entry in entries)
                Text(
                  '${catalog.firstWhere((m) => m['id'] == entry.material)['nama']} · ${entry.weight.text} ${catalog.firstWhere((m) => m['id'] == entry.material)['satuan']}',
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan setoran'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true || busy) return;
    pending = {
      'kunci': key,
      'sesi': session,
      'asal': kind,
      'rt': kind == 'kolektif' ? rt : null,
      'anggota': kind == 'perorangan' ? member!['id'] : null,
      'baris': entries
          .map(
            (e) => {
              'material': e.material,
              'jumlah': e.weight.text.trim().replaceAll(',', '.'),
              'harga_setor': catalog.firstWhere(
                (m) => m['id'] == e.material,
              )['harga_setor'],
            },
          )
          .toList(),
    };
    await sendPendingDeposit();
  }

  Future<void> sendPendingDeposit() async {
    final payload = pending;
    if (busy || payload == null) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final api = store;
      if (!api.demo) await saveDraft(owner, draft());
      final result = asData(await api.rpc('catat_setoran', payload));
      if (mounted) await finish(result);
    } catch (error) {
      if (!mounted) return;
      if (error is BankError ||
          error is PostgrestException &&
              const ['PT400', 'PT403', 'PT409'].contains(error.code)) {
        pending = null;
        if (error is PostgrestException && error.code == 'PT409') {
          ref.invalidate(readProvider(query('katalog_timbang')));
        }
        if (!store.demo) await keepDraft();
      }
      if (mounted) {
        setState(() {
          message = errorMessage(error);
          busy = false;
        });
      }
    }
  }

  void next() {
    final previous = List<MaterialEntry>.of(entries);
    setState(() {
      receipt = null;
      key = const Uuid().v4();
      kind = 'perorangan';
      rt = null;
      member = null;
      matches = [];
      searched = false;
      search.clear();
      entries
        ..clear()
        ..add(MaterialEntry());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final e in previous) {
        e.dispose();
      }
    });
  }

  @override
  void dispose() {
    search.dispose();
    for (final e in entries) {
      e.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = receipt;
    return PageBody(
      max: 820,
      children: [
        if (restoring)
          const Center(child: CircularProgressIndicator())
        else if (current != null) ...[
          const PageTitle(
            'Setoran tercatat',
            'Simpan atau bagikan bukti resmi kepada penyetor.',
          ),
          const SizedBox(height: 18),
          ReceiptDetails(current),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: next,
            icon: const Icon(LucideIcons.plus),
            label: const Text('Setoran berikutnya'),
          ),
        ] else ...[
          const PageTitle(
            'Catat setoran',
            'Cocokkan penyetor dan hasil timbang sebelum menyimpan.',
          ),
          const SizedBox(height: 18),
          if (message != null) ...[
            FeedbackLine(message!, error: true),
            const SizedBox(height: 12),
          ],
          if (pending != null) ...[
            const FeedbackLine(
              'Permintaan belum terkonfirmasi. Coba lagi untuk melanjutkan dengan ID bukti yang sama.',
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy ? null : sendPendingDeposit,
              icon: const Icon(LucideIcons.check, size: 17),
              label: Text(busy ? 'Mengonfirmasi…' : 'Coba lagi'),
            ),
          ] else if (sessions.isEmpty)
            const EmptyPanel(
              'Tidak ada sesi timbang aktif',
              'Pengurus perlu menugaskan Anda pada sesi aktif sebelum hasil timbang bisa dicatat.',
              icon: LucideIcons.calendarDays,
            )
          else
            LoadRows(
              query('katalog_timbang'),
              builder: (catalog) => Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AbsorbPointer(
                      absorbing: busy,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Panel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sesi dan penyetor',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 14),
                                DropdownButtonFormField<String>(
                                  key: ValueKey(session),
                                  initialValue:
                                      sessions.any((s) => s['id'] == session)
                                      ? session
                                      : null,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Sesi timbang',
                                  ),
                                  items: [
                                    for (final s in sessions)
                                      DropdownMenuItem(
                                        value: str(s['id']),
                                        child: Text(str(s['lokasi'])),
                                      ),
                                  ],
                                  onChanged: (id) => setState(() {
                                    session = id;
                                    member = null;
                                    matches = [];
                                    searched = false;
                                    searchRevision++;
                                    searching = false;
                                  }),
                                  validator: requiredText,
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  'Petugas: ${widget.profile['nama']}  ·  ${dateLabel(dateIso(wibNow()))}',
                                  style: const TextStyle(color: muted),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final (id, label) in [
                                      ('perorangan', 'Perorangan'),
                                      ('kolektif', 'Kolektif RT'),
                                    ])
                                      ChoiceChip(
                                        label: Text(label),
                                        selected: kind == id,
                                        onSelected: (_) =>
                                            setState(() => kind = id),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 13),
                                if (kind == 'kolektif')
                                  DropdownButtonFormField<String>(
                                    initialValue: rt,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'RT asal',
                                    ),
                                    items: [
                                      for (final row in rows(
                                        widget.profile['rt_list'],
                                      ))
                                        DropdownMenuItem(
                                          value: str(row['id']),
                                          child: Text('RT ${row['nomor']}'),
                                        ),
                                    ],
                                    onChanged: (id) => setState(() => rt = id),
                                    validator: requiredText,
                                  )
                                else if (member != null)
                                  EntryTile(
                                    icon: LucideIcons.userRoundCheck,
                                    title: str(member!['nama']),
                                    subtitle:
                                        'RT ${member!['rt']} · ${member!['nomor']}',
                                    side: TextButton(
                                      onPressed: () =>
                                          setState(() => member = null),
                                      child: const Text('Ubah'),
                                    ),
                                  )
                                else ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: search,
                                          onSubmitted: (_) => findMember(),
                                          textInputAction:
                                              TextInputAction.search,
                                          decoration: const InputDecoration(
                                            labelText:
                                                'Nama atau nomor anggota',
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      IconButton.filled(
                                        tooltip: 'Cari anggota',
                                        onPressed: searching
                                            ? null
                                            : findMember,
                                        icon: const Icon(LucideIcons.search),
                                      ),
                                    ],
                                  ),
                                  if (searching)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 10),
                                      child: LinearProgressIndicator(
                                        semanticsLabel: 'Mencari anggota',
                                      ),
                                    )
                                  else if (searched && matches.isEmpty)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 10),
                                      child: Text(
                                        'Anggota belum ditemukan. Periksa nama atau nomor.',
                                      ),
                                    )
                                  else
                                    for (final result in matches)
                                      EntryTile(
                                        icon: LucideIcons.userRound,
                                        title: str(result['nama']),
                                        subtitle:
                                            'RT ${result['rt']} · ${result['nomor']}',
                                        onTap: () =>
                                            setState(() => member = result),
                                      ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Material dan hasil timbang',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 9),
                          MaterialInputs(
                            entries: entries,
                            catalog: catalog,
                            onChange: () => setState(() {}),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: [
                        FilledButton.icon(
                          onPressed: busy ? null : () => submit(catalog),
                          icon: const Icon(LucideIcons.check, size: 17),
                          label: const Text('Periksa setoran'),
                        ),
                        OutlinedButton(
                          onPressed: busy ? null : keepDraft,
                          child: const Text('Simpan draf'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class ReceiptDetails extends ConsumerWidget {
  const ReceiptDetails(this.receipt, {super.key, this.canCorrect = false});
  final Data receipt;
  final bool canCorrect;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final simulation = ref.watch(storeProvider).demo;
    final detail = rows(receipt['baris']);
    final number = str(receipt['nomor_bukti']);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const IconTile(LucideIcons.receiptText),
              Text(number, style: Theme.of(context).textTheme.titleLarge),
              StatusPill(
                statusLabel(receipt['status']),
                tone: str(receipt['status']),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text('${receipt['asal']} · RT ${receipt['rt']}'),
          Text(
            dateLabel(receipt['waktu'], withTime: true),
            style: const TextStyle(color: muted),
          ),
          Text(
            '${receipt['lokasi']} · ${receipt['petugas']}',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 12),
          const Divider(),
          for (final row in detail)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(str(row['material'])),
                        Text(
                          hargaLabel(row),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${quantity(row['jumlah'])} ${row['satuan']}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          const Divider(),
          Text(
            nilaiSetoran(detail),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Text(
            'Nilai acuan saat timbang. Penerimaan kas dicatat saat pembeli membayar.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final text = [
                    if (simulation) 'LATIHAN • Tidak berlaku sebagai bukti RW',
                    'Bukti Bank Sampah Klasik $number',
                    str(receipt['asal']),
                    dateLabel(receipt['waktu'], withTime: true),
                    for (final r in detail)
                      '${r['material']}: ${quantity(r['jumlah'])} ${r['satuan']} • ${hargaLabel(r)}',
                    nilaiSetoran(detail),
                  ].join('\n');
                  try {
                    await SharePlus.instance.share(ShareParams(text: text));
                  } catch (_) {
                    if (context.mounted) {
                      toast(
                        context,
                        'Berbagi belum tersedia di perangkat ini.',
                      );
                    }
                  }
                },
                icon: const Icon(LucideIcons.share2, size: 16),
                label: const Text('Bagikan bukti'),
              ),
              if (canCorrect && receipt['status'] != 'menunggu')
                OutlinedButton(
                  onPressed: () => proposeCorrection(context, receipt),
                  child: const Text('Ajukan koreksi'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> proposeCorrection(BuildContext context, Data receipt) async {
  final before = rows(receipt['baris']);
  final reason = TextEditingController();
  final updates = [
    for (final row in before) TextEditingController(text: str(row['jumlah'])),
  ];
  final result = await editTransaction(
    context,
    title: 'Ajukan koreksi',
    operation: 'ajukan_koreksi',
    submit: 'Ajukan',
    parts: (context, refresh) => (
      fields: [
        for (var i = 0; i < before.length; i++) ...[
          field(
            str(before[i]['material']),
            updates[i],
            suffix: str(before[i]['satuan']),
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            validate: (v) =>
                normalizeQuantity(str(v), before[i]['presisi'] as int? ?? 3) ==
                    null
                ? 'Periksa jumlah baru.'
                : null,
          ),
          const SizedBox(height: 11),
        ],
        field('Alasan koreksi', reason, lines: 2, maxLength: 500),
      ],
      values: () => {
        'target': receipt['id'],
        'alasan': reason.text.trim(),
        'usulan': [
          for (var i = 0; i < before.length; i++)
            {
              'detail_id': before[i]['id'],
              'jumlah': updates[i].text.trim().replaceAll(',', '.'),
            },
        ],
      },
      dispose: () {
        reason.dispose();
        for (final field in updates) {
          field.dispose();
        }
      },
    ),
  );
  if (context.mounted && result != null) {
    toast(context, 'Koreksi dikirim ke bendahara.');
    final route = ModalRoute.of(context);
    if (route is DialogRoute) Navigator.pop(context);
  }
}

Future<void> openReceipt(
  BuildContext context,
  String id, {
  bool canCorrect = false,
}) => showDialog<void>(
  context: context,
  useRootNavigator: false,
  builder: (context) => Consumer(
    builder: (context, ref, _) => _ReceiptDialog(
      store: ref.watch(storeProvider),
      id: id,
      canCorrect: canCorrect,
    ),
  ),
);

class _ReceiptDialog extends StatefulWidget {
  const _ReceiptDialog({
    required this.store,
    required this.id,
    required this.canCorrect,
  });
  final BankStore store;
  final String id;
  final bool canCorrect;
  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<_ReceiptDialog> {
  late final proof = widget.store.rpc('buka_bukti', {'id': widget.id});
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Bukti setoran'),
    content: SizedBox(
      width: 530,
      child: SingleChildScrollView(
        child: FutureBuilder(
          future: proof,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return FeedbackLine(errorMessage(snapshot.error!), error: true);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return ReceiptDetails(
              asData(snapshot.data),
              canCorrect: widget.canCorrect,
            );
          },
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
    ],
  );
}

class Donations extends ConsumerStatefulWidget {
  const Donations({super.key, this.resident = false, this.canCorrect = false});
  final bool resident, canCorrect;
  @override
  ConsumerState<Donations> createState() => _DonationsState();
}

class _DonationsState extends ConsumerState<Donations> {
  String? month;
  int start = 0;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      PageTitle(
        widget.resident ? 'Riwayat saya' : 'Buku setoran',
        widget.resident
            ? 'Bukti setoran yang terhubung ke nomor anggota Anda.'
            : 'Setoran petugas muncul di sini setelah disimpan. Buka nomor bukti untuk melihat berat dan harga saat timbang.',
        action: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            IconButton(
              tooltip: 'Perbarui buku setoran',
              icon: const Icon(Icons.refresh),
              onPressed: () => ref.invalidate(
                readProvider(
                  query(
                    widget.resident ? 'riwayat_saya' : 'buku:setoran',
                    filter: month,
                    start: start,
                  ),
                ),
              ),
            ),
            if (month != null)
              TextButton(
                onPressed: () => setState(() {
                  month = null;
                  start = 0;
                }),
                child: const Text('Semua waktu'),
              ),
            MonthControl(
              period: month ?? monthIso(wibNow()),
              onChange: (v) => setState(() {
                month = v;
                start = 0;
              }),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      LoadRows(
        query(
          widget.resident ? 'riwayat_saya' : 'buku:setoran',
          filter: month,
          start: start,
        ),
        builder: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.isEmpty)
              EmptyPanel(
                'Belum ada setoran',
                widget.resident
                    ? 'Bukti muncul di sini setelah petugas mencatat setoran untuk nomor anggota Anda.'
                    : 'Setoran yang sesuai periode akan tampil di sini.',
              ),
            if (data.isNotEmpty)
              ReceiptList(
                data,
                showOrigin: !widget.resident,
                canCorrect: widget.canCorrect,
              ),
            Paging(
              start: start,
              count: data.length,
              change: (v) => setState(() => start = v),
            ),
          ],
        ),
      ),
    ],
  );
}

class Paging extends StatelessWidget {
  const Paging({
    super.key,
    required this.start,
    required this.count,
    required this.change,
  });
  final int start, count;
  final ValueChanged<int> change;
  @override
  Widget build(BuildContext context) {
    if (start == 0 && count < pageSize) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Wrap(
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed: start == 0 ? null : () => change(start - pageSize),
            child: const Text('Sebelumnya'),
          ),
          OutlinedButton(
            onPressed: count < pageSize ? null : () => change(start + pageSize),
            child: const Text('Berikutnya'),
          ),
        ],
      ),
    );
  }
}

class ReceiptList extends StatelessWidget {
  const ReceiptList(
    this.data, {
    super.key,
    this.showOrigin = true,
    this.canCorrect = false,
  });
  final List<Data> data;
  final bool showOrigin, canCorrect;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 660;
      if (wide) {
        return Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            width: double.infinity,
            child: DataTable(
              horizontalMargin: 12,
              columnSpacing: 15,
              columns: [
                const DataColumn(label: Text('Nomor bukti')),
                if (showOrigin) const DataColumn(label: Text('Penyetor')),
                const DataColumn(label: Text('Tanggal')),
                const DataColumn(label: Text('Status')),
                const DataColumn(label: Text('Bukti')),
              ],
              rows: [
                for (final d in data)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          str(d['nomor_bukti']),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (showOrigin) DataCell(Text(str(d['asal']))),
                      DataCell(Text(dateLabel(d['waktu']))),
                      DataCell(
                        StatusPill(
                          statusLabel(d['status']),
                          tone: str(d['status']),
                        ),
                      ),
                      DataCell(
                        IconButton(
                          tooltip: 'Buka bukti ${d['nomor_bukti']}',
                          icon: const Icon(LucideIcons.arrowUpRight, size: 17),
                          onPressed: () => openReceipt(
                            context,
                            str(d['id']),
                            canCorrect: canCorrect,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      }
      return Panel(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            for (final (i, d) in data.indexed) ...[
              if (i > 0) const Divider(),
              EntryTile(
                icon: LucideIcons.receiptText,
                title: str(d['nomor_bukti']),
                subtitle:
                    '${showOrigin ? '${d['asal']} · ' : ''}${dateLabel(d['waktu'])}\n${rows(d['baris']).map((r) => '${quantity(r['jumlah'])} ${r['satuan']}').join(' · ')}',
                onTap: () =>
                    openReceipt(context, str(d['id']), canCorrect: canCorrect),
              ),
            ],
          ],
        ),
      );
    },
  );
}
