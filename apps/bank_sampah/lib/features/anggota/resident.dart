import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/data.dart';
import '../../app/theme.dart';
import '../../shared/ui.dart';
import '../../shared/jenis_rekap.dart';
import '../../shared/panduan_peran.dart';
import '../../app/updates.dart';
import '../setoran/setoran.dart';

final _tabungan = FutureProvider.autoDispose.family<Data, String>(
  (ref, account) async => asData(await ref.watch(storeProvider).rpc('baca_rw')),
);

class SaldoWarga extends ConsumerWidget {
  const SaldoWarga(this.account, {super.key});
  final String account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = _tabungan(account);
    return Panel(
      child: ref
          .watch(provider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Column(
              children: [
                Text(errorMessage(error)),
                TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
            data: (data) {
              final journal = rows(data['jurnal']);
              final pending = rows(data['bukti']).where(
                (t) => const [
                  'Menunggu Verifikasi',
                  'Perlu Koreksi',
                ].contains(t['status']),
              );
              final available = journal.fold<int>(
                0,
                (a, j) => a + (j['tabungan'] as int),
              );
              final waiting = pending
                  .expand((t) => rows(t['baris']))
                  .fold<int>(0, (a, b) => a + (b['nilai'] as num).toInt());
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Saldo Saya')),
                      IconButton(
                        tooltip: 'Perbarui saldo',
                        onPressed: () => ref.invalidate(provider),
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  Text(
                    rupiah(available),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text('Menunggu verifikasi · ${rupiah(waiting)}'),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Mutasi tabungan'),
                    children: [
                      for (final j in journal.reversed)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${j['kategori']} · ${j['ref']}'),
                          subtitle: Text(
                            '${dateLabel(j['tanggal'])} · ${rupiah(j['tabungan'])}',
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
    );
  }
}

class ResidentHome extends StatelessWidget {
  const ResidentHome(
    this.profile, {
    super.key,
    required this.history,
    required this.schedule,
  });
  final Data profile;
  final VoidCallback history, schedule;
  @override
  Widget build(BuildContext context) => PageBody(
    max: 780,
    children: [
      Container(
        padding: const EdgeInsets.all(23),
        decoration: BoxDecoration(
          color: forestDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: -18,
              bottom: -16,
              child: ExcludeSemantics(
                child: Icon(
                  LucideIcons.leaf,
                  size: 116,
                  color: Color(0xFF24563A),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VILA BUKIT TIDAR',
                  style: TextStyle(
                    color: leaf,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Halo, ${str(profile['nama']).split(' ').first}!',
                  style: const TextStyle(
                    fontSize: 33,
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'RT ${profile['rt']} · ${profile['nomor']}',
                  style: const TextStyle(color: Color(0xFFD2EBD9)),
                ),
              ],
            ),
          ],
        ),
      ),
      if (appEnvironment != 'demo' &&
          const bool.fromEnvironment('LAYANAN_RW')) ...[
        const SizedBox(height: 16),
        SaldoWarga(str(profile['id'])),
      ],
      const SizedBox(height: 22),
      Row(
        children: [
          Expanded(
            child: Text(
              'Jadwal terdekat',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          TextButton(onPressed: schedule, child: const Text('Lihat semua')),
        ],
      ),
      LoadRows(
        query('jadwal_publik'),
        builder: (data) {
          final row = data
              .where(
                (d) =>
                    d['status'] == 'terjadwal' &&
                    (wibDate(d['mulai'])?.isAfter(wibNow()) ?? false),
              )
              .firstOrNull;
          return row == null
              ? const EmptyPanel(
                  'Jadwal belum tersedia',
                  'Pengurus akan menampilkan jadwal timbang berikutnya di sini.',
                  icon: LucideIcons.calendarDays,
                )
              : Panel(
                  padding: const EdgeInsets.all(6),
                  child: EntryTile(
                    icon: LucideIcons.calendarDays,
                    title: str(row['lokasi']),
                    subtitle: dateLabel(
                      row['mulai'],
                      withTime: true,
                      weekday: true,
                    ),
                    onTap: schedule,
                  ),
                );
        },
      ),
      const SizedBox(height: 22),
      Row(
        children: [
          Expanded(
            child: Text(
              'Bukti terakhir',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          TextButton(onPressed: history, child: const Text('Lihat riwayat')),
        ],
      ),
      LoadRows(
        query('riwayat_saya'),
        builder: (data) => data.isEmpty
            ? const EmptyPanel(
                'Belum ada setoran',
                'Bukti pertama akan muncul setelah setoran dicatat.',
              )
            : ReceiptList(data.take(2).toList(), showOrigin: false),
      ),
      const SizedBox(height: 22),
      Text('Ringkasan kolektif', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      LoadRows(
        query('laporan_publik'),
        builder: (data) {
          final report = data.firstOrNull;
          if (report == null) {
            return const EmptyPanel(
              'Laporan belum terbit',
              'Pengurus akan menerbitkan rekap kegiatan berkala.',
            );
          }
          final agg = asData(report['agregat']);
          return Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  monthLabel(report['periode']),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 7),
                Text(
                  '${agg['total_setoran']} setoran · ${rupiah(agg['penerimaan'])} penerimaan penjualan',
                ),
                Text(
                  'Terbit ${dateLabel(report['terbit'])}',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                if (portalUrl.isNotEmpty)
                  TextButton(
                    onPressed: () => openWeb(context, portalUrl),
                    child: const Text('Buka portal warga'),
                  ),
              ],
            ),
          );
        },
      ),
    ],
  );
}

class ResidentSchedule extends StatelessWidget {
  const ResidentSchedule({super.key});
  @override
  Widget build(BuildContext context) => PageBody(
    max: 780,
    children: [
      const PageTitle(
        'Jadwal timbang',
        'Periksa waktu, lokasi, dan material sebelum ke depo.',
      ),
      const SizedBox(height: 16),
      LoadRows(
        query('jadwal_publik'),
        builder: (data) => data.isEmpty
            ? const EmptyPanel(
                'Jadwal belum tersedia',
                'Jadwal yang diumumkan pengurus akan tampil di sini.',
              )
            : Panel(
                padding: const EdgeInsets.all(6),
                child: Column(
                  children: [
                    for (final (i, row) in data.indexed) ...[
                      if (i > 0) const Divider(),
                      EntryTile(
                        icon: LucideIcons.calendarDays,
                        title: str(row['lokasi']),
                        subtitle:
                            '${dateLabel(row['mulai'], withTime: true)}\n${row['kontak_resmi']}',
                        side: StatusPill(
                          statusLabel(row['status']),
                          tone: str(row['status']),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
      const SizedBox(height: 20),
      Text('Material diterima', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      LoadRows(
        query('material_publik'),
        builder: (data) => data.isEmpty
            ? const EmptyPanel(
                'Katalog belum tersedia',
                'Pengurus akan memperbarui jenis material yang diterima.',
              )
            : Panel(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final row in data)
                      StatusPill('${row['nama']} · ${row['satuan']}'),
                  ],
                ),
              ),
      ),
      const SizedBox(height: 20),
      const JenisRekap(),
      const SizedBox(height: 20),
      Text('Berita RW', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      LoadRows(
        query('berita_publik'),
        builder: (data) => data.isEmpty
            ? const EmptyPanel(
                'Belum ada berita',
                'Tautan berita kegiatan akan ditampilkan setelah diterbitkan.',
              )
            : Panel(
                padding: const EdgeInsets.all(6),
                child: Column(
                  children: [
                    for (final row in data)
                      EntryTile(
                        icon: LucideIcons.newspaper,
                        title: str(row['judul']),
                        subtitle: dateLabel(row['tanggal']),
                        onTap: () => openWeb(context, str(row['url'])),
                      ),
                  ],
                ),
              ),
      ),
    ],
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage(this.profile, {super.key, required this.signOut});
  final Data profile;
  final VoidCallback signOut;
  @override
  Widget build(BuildContext context) => PageBody(
    max: 740,
    children: [
      const PageTitle('Akun', 'Informasi akun Bank Sampah Klasik.'),
      const SizedBox(height: 15),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconTile(LucideIcons.userRound),
            const SizedBox(height: 12),
            Text(
              str(profile['nama']),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (profile['nomor'] != null)
              Text('RT ${profile['rt']} · ${profile['nomor']}')
            else
              const Text('Petugas timbang'),
            const SizedBox(height: 15),
            const PanduanPeran(),
            const UpdateButton(),
            OutlinedButton.icon(
              onPressed: signOut,
              icon: const Icon(LucideIcons.logOut, size: 16),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    ],
  );
}
