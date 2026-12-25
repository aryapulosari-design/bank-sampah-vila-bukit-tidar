import 'dart:convert';

import 'package:uuid/uuid.dart';

import 'data.dart';
import 'jenis_rw.dart';
import 'rust_core.dart';

class DemoStore extends BankStore {
  // Bukti awal hanya memakai lima material latihan yang lama.
  static const initialMaterialCount = 5;

  DemoStore() {
    final now = wibNow();
    for (var i = 0; i < 18; i++) {
      final member = members[i % members.length],
          material = catalog[i % initialMaterialCount];
      final day = (now.day - i % 6).clamp(1, now.day);
      final collective = i % 4 == 2;
      deposits.add({
        'id': 'demo-$i',
        'nomor_bukti': 'BS-${(31 - i).toString().padLeft(5, '0')}',
        'waktu': jakartaWire(DateTime(now.year, now.month, day), 9, 50 - i),
        'kolektif': collective,
        'asal': collective ? 'Kolektif RT 10' : member['nama'],
        'anggota_id': collective ? null : member['id'],
        'rt': collective ? '10' : member['rt'],
        'petugas': 'Dimas Pratama',
        'lokasi': location,
        'status': 'sah',
        'baris': [
          detail(material, '${12 + i % 7}.5'),
          if (i % 3 == 0 && material['id'] != 'kardus') detail(catalog[1], '8'),
        ],
      });
    }
    sales.add({
      'id': 'jual-contoh',
      'pembeli': 'Mitra Daur Ulang',
      'diserahkan': jakartaWire(now, 8),
      'nilai_jual': '20000',
      'diterima': '12000',
      'sisa_tagihan': '8000',
      'status': 'sebagian',
      'baris': [
        {
          ...detail(catalog.first, '10'),
          'harga_rp': '2000',
          'nilai_rp': '20000',
        },
      ],
      'pembayaran': <Data>[
        {
          'id': 'bayar-contoh',
          'diterima': jakartaWire(now, 9),
          'nominal_rp': '12000',
          'referensi': 'SIM-01',
        },
      ],
    });
    reports.add({
      'periode': monthIso(DateTime(now.year, now.month - 1)),
      'revisi': 1,
      'terbit': jakartaWire(now),
      'penerbit': 'Nanda Putri',
      'agregat': {
        'total_setoran': 24,
        'nilai_penjualan': '240000',
        'penerimaan': '185000',
        'material': [
          {'nama': 'Botol PET', 'satuan': 'kg', 'jumlah': '38.5'},
          {'nama': 'Kardus', 'satuan': 'kg', 'jumlah': '67'},
          {'nama': 'Minyak jelantah', 'satuan': 'liter', 'jumlah': '15'},
        ],
      },
    });
  }
  static const location = 'Depo Vila Bukit Tidar';
  @override
  bool get demo => true;
  Data? profile;
  final members = <Data>[
    {'id': 'ani-1', 'nama': 'Ani Rahma', 'rt': '10', 'nomor': 'KL-001'},
    {'id': 'ani-2', 'nama': 'Ani Rahma', 'rt': '12', 'nomor': 'KL-002'},
    {'id': 'budi', 'nama': 'Budi Santoso', 'rt': '10', 'nomor': 'KL-012'},
  ];
  final catalog = <Data>[
    {
      'id': 'botol',
      'nama': 'Botol PET',
      'satuan': 'kg',
      'presisi': 3,
      'aktif': true,
    },
    {
      'id': 'kardus',
      'nama': 'Kardus',
      'satuan': 'kg',
      'presisi': 3,
      'aktif': true,
    },
    {
      'id': 'jelantah',
      'nama': 'Minyak jelantah',
      'satuan': 'liter',
      'presisi': 2,
      'aktif': true,
    },
    {
      'id': 'kertas',
      'nama': 'Kertas campur',
      'satuan': 'kg',
      'presisi': 3,
      'aktif': true,
    },
    {
      'id': 'aluminium',
      'nama': 'Kaleng aluminium',
      'satuan': 'kg',
      'presisi': 3,
      'aktif': true,
    },
    for (final item in jenisRekapOktober.entries)
      if (item.key != 'kardus')
        {
          'id': item.key,
          'nama': item.value,
          'satuan': 'kg',
          'presisi': 3,
          'aktif': true,
        },
  ];
  final deposits = <Data>[],
      sales = <Data>[],
      reports = <Data>[],
      corrections = <Data>[];
  final opening = <String, int>{};
  final requests = <String, (String, dynamic)>{};
  final rts = <Data>[
    {'id': 'rt-10', 'nomor': '10'},
    {'id': 'rt-12', 'nomor': '12'},
  ];
  final schedules = <Data>[
    {
      'id': 'jadwal-1',
      'lokasi': location,
      'status': 'terjadwal',
      'mulai': jakartaWire(wibNow().add(const Duration(days: 6)), 8),
      'kontak_resmi': 'Sekretariat RW XI',
    },
  ];
  final news = <Data>[
    {
      'id': 'berita-1',
      'judul': 'Kerja sama RW XI Merjosari dan Human Roots',
      'tanggal': '2026-01-23',
      'terbit': true,
      'url': 'https://rw11merjosari.org/2026/01/23/rw-xi-merjosari-teken-mou-dengan-human-roots-wujudkan-kemandirian-ekonomi-dan-lingkungan-berkelanjutan/',
    },
  ];

  @override
  Future<Data?> restore() async => profile;
  @override
  Future<Data> signIn(String email, String password) async {
    profile = switch (email) {
      'bendahara' => {
        'id': 'demo-bendahara',
        'peran': email,
        'nama': 'Nanda Putri',
      },
      'petugas' => {
        'id': 'demo-petugas',
        'peran': email,
        'nama': 'Dimas Pratama',
        'rt_list': rts,
        'sesi': [
          {'id': 'sesi-demo', 'lokasi': location},
        ],
      },
      'warga' => {...members.first, 'peran': email, 'anggota_id': 'ani-1'},
      _ => throw const BankError('Pilih peran simulasi.'),
    };
    return profile!;
  }

  @override
  Future<void> signOut(Data? current) async => profile = null;

  Data detail(Data m, String qty) => {
    'id': const Uuid().v4(),
    'material_id': m['id'],
    'material': m['nama'],
    'jumlah': qty,
    'satuan': m['satuan'],
    'presisi': m['presisi'],
  };
  int milli(dynamic n) => rustCore<int>('milli', {'value': str(n)});
  String decimal(int n) => rustCore<String>('format_milli', {'value': n});
  String sumMoney(Iterable<Data> values, String key) => rustCore<String>(
    'sum_money',
    {'values': values.map((row) => str(row[key])).toList()},
  );
  int balance(dynamic id) {
    int unitSum(List<Data> source) => source
        .expand((r) => rows(r['baris']))
        .where((r) => r['material_id'] == id)
        .fold(0, (sum, r) => sum + milli(r['jumlah']));
    return (opening[id] ?? 0) + unitSum(deposits) - unitSum(sales);
  }

  void require(List<String> roles) {
    if (!roles.contains(profile?['peran'])) {
      throw const BankError('Akses untuk peran ini tidak tersedia.');
    }
  }

  Data find(List<Data> list, dynamic id) => list.firstWhere(
    (r) => r['id'] == id,
    orElse: () => throw const BankError('Data tidak tersedia.'),
  );
  bool matches(dynamic raw, String? period) =>
      period == null || monthIso(wibDate(raw)!) == period;

  @override
  Future<List<Data>> read(Query q) async {
    final (source: source, filter: filter, start: start) = q;
    if (source == 'buku:setoran') {
      require(['petugas', 'bendahara']);
    } else if (source.startsWith('buku:') || source == 'stok_internal') {
      require(['bendahara']);
    }
    final Iterable<Data> result = switch (source) {
      'jadwal_publik' => schedules.where((x) => x['status'] != 'draf'),
      'material_publik' ||
      'katalog_timbang' => catalog.where((x) => x['aktif'] == true),
      'berita_publik' => news.where((x) => x['terbit'] == true),
      'laporan_publik' => reports.reversed.fold(<String, Data>{}, (latest, x) {
        latest.putIfAbsent(str(x['periode']), () => x);
        return latest;
      }).values,
      'riwayat_saya' => deposits.where(
        (x) =>
            profile?['peran'] == 'warga' &&
            x['anggota_id'] == profile?['anggota_id'] &&
            matches(x['waktu'], filter),
      ),
      'stok_internal' => catalog.map(
        (x) => {
          ...x,
          'material_id': x['id'],
          'jumlah': decimal(balance(x['id'])),
        },
      ),
      'buku:setoran' => deposits.where((x) => matches(x['waktu'], filter)),
      'buku:penjualan' => sales.where((x) => matches(x['diserahkan'], filter)),
      'buku:koreksi' => corrections,
      'buku:laporan' => reports.reversed,
      'buku:jadwal' => schedules,
      'buku:material' => catalog,
      'buku:berita' => news,
      _ => const [],
    };
    return rows(
      jsonDecode(jsonEncode(result.skip(start).take(pageSize).toList())),
    );
  }

  Data preview(String period) {
    final subset = deposits.where((r) => matches(r['waktu'], period));
    final material = <String, Data>{};
    for (final d in subset.expand((r) => rows(r['baris']))) {
      final name = str(d['material']);
      material[name] = {
        'nama': name,
        'satuan': d['satuan'],
        'jumlah': decimal(
          milli(material[name]?['jumlah'] ?? '0') + milli(d['jumlah']),
        ),
      };
    }
    final a = {
      'total_setoran': subset.length,
      'nilai_penjualan': sumMoney(
        sales.where((r) => matches(r['diserahkan'], period)),
        'nilai_jual',
      ),
      'penerimaan': sumMoney(
        sales
            .expand((r) => rows(r['pembayaran']))
            .where((r) => matches(r['diterima'], period)),
        'nominal_rp',
      ),
      'material': material.values.toList(),
      'stok': catalog
          .map(
            (m) => {
              'nama': m['nama'],
              'satuan': m['satuan'],
              'awal': decimal(opening[m['id']] ?? 0),
              'akhir': decimal(balance(m['id'])),
            },
          )
          .toList(),
    };
    final n = 1 + reports.where((r) => r['periode'] == period).length;
    return {
      'periode': period,
      'agregat': a,
      'revisi': n,
      'versi': jsonEncode([a, n]),
    };
  }

  List<Data> inputs(Data args, {bool selling = false}) {
    final entry = rows(args['baris']), seen = <String>{};
    if (entry.isEmpty) throw const BankError('Tambahkan material.');
    return entry.map((e) {
      final m = find(catalog, e['material']);
      final qty = normalizeQuantity(str(e['jumlah']), m['presisi'] as int);
      if (qty == null ||
          !seen.add(str(m['id'])) ||
          (!selling && m['aktif'] != true)) {
        throw const BankError('Periksa jumlah dan pilihan material.');
      }
      final row = detail(m, qty);
      if (!selling) {
        if (e.containsKey('harga_setor') &&
            e['harga_setor'] != m['harga_setor']) {
          throw const BankError(
            'Harga berubah. Muat ulang katalog dan periksa setoran.',
          );
        }
        return {...row, 'harga_setor': m['harga_setor']};
      }
      if (balance(m['id']) < milli(qty)) {
        throw const BankError('Stok berubah atau tidak mencukupi.');
      }
      final line = rustCore<Data?>('sale_value', {
        'weight': qty,
        'price': str(e['harga_rp']),
      });
      if (line == null) {
        throw const BankError('Nilai jual terlalu kecil.');
      }
      return {...row, 'harga_rp': line['price'], 'nilai_rp': line['total']};
    }).toList();
  }

  @override
  Future<dynamic> rpc(String name, [Data args = const {}]) async {
    final key = '${profile?['id']}:${args['kunci']}';
    if (name == 'status_permintaan') return requests[key]?.$2;
    if (const [
      'cari_anggota',
      'catat_setoran',
      'ajukan_koreksi',
    ].contains(name)) {
      require(['petugas']);
    } else if (name != 'buka_bukti') {
      require(['bendahara']);
    }
    final finger = jsonEncode([name, args]);
    if (args['kunci'] != null && requests.containsKey(key)) {
      if (requests[key]!.$1 != finger) {
        throw const BankError('ID permintaan telah dipakai.');
      }
      return jsonDecode(jsonEncode(requests[key]!.$2));
    }
    dynamic result;
    switch (name) {
      case 'cari_anggota':
        final q = str(args['teks']).toLowerCase();
        result = q.length < 2
            ? []
            : members
                  .where(
                    (m) =>
                        str(m['nama']).toLowerCase().contains(q) ||
                        str(m['nomor']).toLowerCase().contains(q),
                  )
                  .toList();
      case 'buka_bukti':
        final proof = find(deposits, args['id']);
        if (profile == null ||
            (profile!['peran'] == 'warga' &&
                proof['anggota_id'] != profile!['anggota_id'])) {
          throw const BankError('Bukti tidak tersedia.');
        }
        result = proof;
      case 'catat_setoran':
        final collective = args['asal'] == 'kolektif';
        final origin = find(
          collective ? rts : members,
          collective ? args['rt'] : args['anggota'],
        );
        final rt = collective ? origin['nomor'] : origin['rt'];
        result = {
          'id': const Uuid().v4(),
          'nomor_bukti':
              'BS-${(deposits.length + 14).toString().padLeft(5, '0')}',
          'waktu': DateTime.now().toUtc().toIso8601String(),
          'kolektif': collective,
          'anggota_id': collective ? null : origin['id'],
          'asal': collective ? 'Kolektif RT $rt' : origin['nama'],
          'rt': rt,
          'petugas': profile!['nama'],
          'lokasi': location,
          'status': 'sah',
          'baris': inputs(args),
        };
        deposits.insert(0, result);
      case 'catat_stok_awal':
        final m = find(catalog, args['material']), id = str(args['material']);
        final qty = normalizeQuantity(
          str(args['kuantitas']),
          m['presisi'] as int,
          allowZero: true,
        );
        if (qty == null || opening.containsKey(id)) {
          throw const BankError('Periksa stok awal dan jumlahnya.');
        }
        opening[id] = milli(qty);
        result = {'id': id, 'jumlah': qty};
      case 'catat_penjualan':
        final d = inputs(args, selling: true), total = sumMoney(d, 'nilai_rp');
        result = {
          'id': const Uuid().v4(),
          'pembeli': args['pembeli'],
          'diserahkan': args['waktu'],
          'nilai_jual': total,
          'diterima': '0',
          'sisa_tagihan': total,
          'status': 'belum',
          'baris': d,
          'pembayaran': <Data>[],
        };
        sales.insert(0, result);
      case 'catat_pembayaran':
        final sale = find(sales, args['penjualan']);
        final payment = rustCore<Data?>('apply_payment', {
          'value': str(args['nominal']),
          'remaining': str(sale['sisa_tagihan']),
          'received': str(sale['diterima']),
        });
        if (payment == null) {
          throw const BankError('Pembayaran melebihi sisa atau tidak valid.');
        }
        if (DateTime.parse(str(args['waktu']))
            .isBefore(DateTime.parse(str(sale['diserahkan'])))) {
          throw const BankError(
            'Tanggal pembayaran sebelum tanggal penyerahan.',
          );
        }
        sale['pembayaran'].add({
          'id': const Uuid().v4(),
          'diterima': args['waktu'],
          'nominal_rp': payment['nominal'],
          'referensi': args['referensi'],
        });
        sale['diterima'] = payment['received'];
        sale['sisa_tagihan'] = payment['remaining'];
        sale['status'] = payment['remaining'] == '0' ? 'lunas' : 'sebagian';
        result = sale;
      case 'ajukan_koreksi':
        final proof = find(deposits, args['target']);
        if (proof['status'] == 'menunggu') {
          throw const BankError('Bukti ini sedang diperiksa.');
        }
        result = {
          'id': const Uuid().v4(),
          'target_id': proof['id'],
          'nomor_bukti': proof['nomor_bukti'],
          'status': 'menunggu',
          'usulan': args['usulan'],
          'sebelum': rows(proof['baris']),
          'alasan': args['alasan'],
          'pengusul': profile!['nama'],
          'waktu': DateTime.now().toUtc().toIso8601String(),
        };
        proof['status'] = 'menunggu';
        corrections.insert(0, result);
      case 'putuskan_koreksi':
        final change = find(corrections, args['id']),
            proof = find(deposits, change['target_id']);
        if (change['status'] != 'menunggu') {
          throw const BankError('Koreksi sudah diperiksa.');
        }
        if (args['setujui'] == true) {
          final d = rows(proof['baris']);
          for (final e in rows(change['usulan'])) {
            final r = find(d, e['detail_id']);
            if (balance(r['material_id']) +
                    milli(e['jumlah']) -
                    milli(r['jumlah']) <
                0) {
              throw const BankError('Koreksi membuat stok negatif.');
            }
            r['jumlah'] = e['jumlah'];
          }
          proof['baris'] = d;
        }
        change['status'] = proof['status'] = args['setujui'] == true
            ? 'disetujui'
            : 'ditolak';
        change['pemeriksa'] = profile!['nama'];
        change['diperiksa'] = DateTime.now().toUtc().toIso8601String();
        change['alasan_keputusan'] = args['alasan'];
        result = change;
      case 'pratinjau_laporan':
        result = preview(str(args['periode']));
      case 'terbitkan_laporan':
        final current = preview(str(args['periode']));
        if (current['versi'] != args['versi']) {
          throw const BankError(
            'Data laporan berubah. Buka pratinjau terbaru.',
          );
        }
        final aggregate = asData(current['agregat'])..remove('stok');
        result = {
          ...current,
          'agregat': aggregate,
          'alasan_revisi': args['alasan'],
          'terbit': DateTime.now().toUtc().toIso8601String(),
          'penerbit': profile!['nama'],
        };
        reports.add(result);
      case 'simpan_harga':
        final material = find(catalog, args['material']);
        final price = args['harga'] as int;
        if (material['aktif'] != true || price < 1 || price > 10000000) {
          throw const BankError('Periksa harga dan status material.');
        }
        material['harga_setor'] = price;
        result = material;
      case 'simpan_jadwal' || 'simpan_material' || 'simpan_berita':
        final list = switch (name) {
          'simpan_jadwal' => schedules,
          'simpan_material' => catalog,
          _ => news,
        };
        if (args['id'] == null) {
          result = {...args, 'id': const Uuid().v4()};
          list.insert(0, result);
        } else {
          result = find(list, args['id'])..addAll(args);
        }
      default:
        throw const BankError('Operasi tidak tersedia.');
    }
    final encoded = jsonEncode(result);
    if (args['kunci'] != null) requests[key] = (finger, jsonDecode(encoded));
    return jsonDecode(encoded);
  }
}
