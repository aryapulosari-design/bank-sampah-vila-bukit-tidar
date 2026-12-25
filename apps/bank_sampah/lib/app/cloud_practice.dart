import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'data.dart';
import 'demo.dart';

final guestFactoryProvider = Provider<Future<CloudPractice> Function(String?)>((
  ref,
) {
  final source = ref.watch(storeProvider);
  return (invite) async {
    if (source is! SupabaseStore) {
      throw const BankError('Koneksi demo belum tersedia.');
    }
    const deviceKey = 'rw11.guest.room.v1';
    final prefs = SharedPreferencesAsync();
    final code =
        invite ?? await prefs.getString(deviceKey) ?? const Uuid().v4();
    if (invite == null) await prefs.setString(deviceKey, code);
    return CloudPractice.guest(source.client, code, joining: invite != null);
  };
});

final practiceFactoryProvider = Provider<CloudPractice Function()>((ref) {
  final source = ref.watch(storeProvider);
  return () {
    if (source is! SupabaseStore || source.client.auth.currentSession == null) {
      throw const BankError(
        'Masuk kembali dengan email untuk membuka latihan.',
      );
    }
    return CloudPractice.forAccount(source.client);
  };
});

// Only the caller's practice document can be read/written. No RW RPC is forwarded.
class CloudPractice extends DemoStore {
  CloudPractice(this.load, this.save, {this.guestCode, this.joining = false});
  final String? guestCode;
  final bool joining;
  final Future<Data?> Function() load;
  final Future<void> Function(String? previous, Data document) save;
  String? revision;
  bool writing = false;

  factory CloudPractice.guest(
    SupabaseClient client,
    String code, {
    required bool joining,
  }) {
    Future<dynamic> call(String? previous, Data? doc) async => await client
        .rpc(
          'ruang_demo',
          params: {
            'kode': code,
            'sebelumnya': previous,
            'berikutnya': doc?['revisi'],
            'dokumen': doc?['isi'],
          },
        )
        .timeout(const Duration(seconds: 15));
    return CloudPractice(
      () async {
        final response = await call(null, null);
        return response == null ? null : asData(response);
      },
      (previous, document) async {
        final saved = asData(await call(previous, document));
        if (saved['revisi'] != document['revisi']) {
          throw const BankError('Simpan demo belum terkonfirmasi.');
        }
      },
      guestCode: code,
      joining: joining,
    );
  }

  factory CloudPractice.forAccount(SupabaseClient client) {
    final owner = client.auth.currentUser!.id;
    final table = client.from('latihan_saya');
    return CloudPractice(
      () async => await table
          .select('isi,revisi')
          .eq('pemilik', owner)
          .maybeSingle()
          .timeout(const Duration(seconds: 15)),
      (previous, document) async {
        if (previous == null) {
          await table
              .insert({'pemilik': owner, ...document})
              .timeout(const Duration(seconds: 15));
        } else {
          final result = await table
              .update(document)
              .eq('pemilik', owner)
              .eq('revisi', previous)
              .select('revisi')
              .maybeSingle()
              .timeout(const Duration(seconds: 15));
          if (result == null) {
            throw const BankError(
              'Latihan berubah di perangkat lain. Buka kembali latihan.',
            );
          }
        }
      },
    );
  }

  Map<String, List<Data>> get lists => {
    'jadwal': schedules,
    'berita': news,
    'katalog': catalog,
    'setoran': deposits,
    'penjualan': sales,
    'koreksi': corrections,
    'laporan': reports,
  };
  Data snapshot() => jsonDecode(
    jsonEncode({
      ...lists,
      'awal': opening,
      'permintaan': {
        for (final entry in requests.entries)
          entry.key: [entry.value.$1, entry.value.$2],
      },
    }),
  ) as Data;

  void install(Data state) {
    for (final entry in lists.entries) {
      entry.value
        ..clear()
        ..addAll(rows(state[entry.key]));
    }
    opening
      ..clear()
      ..addAll(Map<String, int>.from(state['awal'] as Map));
    requests.clear();
    asData(state['permintaan']).forEach((key, value) {
      requests[key] = (value[0] as String, value[1]);
    });
  }

  Future<void> open() async {
    if (writing) throw const BankError('Tunggu penyimpanan latihan selesai.');
    final before = revision;
    var document = await load();
    if (writing || before != revision) {
      throw const BankError('Data berubah. Muat ulang kembali.');
    }
    if (document == null) {
      if (joining || (guestCode != null && revision != null)) {
        throw const BankError(
          'Kode demo tidak ditemukan atau sudah kedaluwarsa.',
        );
      }
      if (revision != null) {
        throw const BankError('Sesi latihan berubah. Masuk kembali.');
      }
      final initial = {'revisi': const Uuid().v4(), 'isi': snapshot()};
      try {
        await save(null, initial);
        document = initial;
      } catch (_) {
        // A second device may already have created the owner's document.
        document = await load();
        if (document == null) rethrow;
      }
    }
    install(asData(document['isi']));
    revision = document['revisi'] as String;
  }

  @override
  Future<Data> signIn(String email, String password) async {
    await open();
    return super.signIn(email, password);
  }

  Future<void> resetPractice() async {
    final previous = revision;
    if (writing || profile != null || previous == null) {
      throw const BankError('Kembali ke pilihan peran sebelum mengatur ulang.');
    }
    writing = true;
    try {
      final clean = CloudPractice(load, save).snapshot();
      final next = const Uuid().v4();
      // The same revision check protects newer work on another device.
      await save(previous, {'revisi': next, 'isi': clean});
      install(clean);
      revision = next;
    } finally {
      writing = false;
    }
  }

  @override
  Future<dynamic> rpc(String name, [Data args = const {}]) async {
    if (writing) throw const BankError('Tunggu penyimpanan latihan selesai.');
    if (const {
      'cari_anggota',
      'buka_bukti',
      'status_permintaan',
      'pratinjau_laporan',
    }.contains(name)) {
      return super.rpc(name, args);
    }
    if (revision == null || args['kunci'] == null) {
      throw const BankError('Buka kembali latihan sebelum menyimpan.');
    }
    writing = true;
    final before = snapshot();
    final next = const Uuid().v4();
    try {
      final result = await super.rpc(name, args);
      try {
        await save(revision, {'revisi': next, 'isi': snapshot()});
      } catch (e) {
        // A timeout can happen after a successful commit. Verify before retrying.
        install(before);
        final remote = await load();
        if (remote?['revisi'] != next) {
          if (e is PostgrestException && e.code == '23514') {
            throw const BankError('Ruang latihan penuh. Hubungi pengurus.');
          }
          if (e is PostgrestException &&
              const {'PT400', 'PT409'}.contains(e.code)) {
            throw BankError(e.message);
          }
          throw const BankError(
            'Latihan belum tersimpan. Buka kembali latihan untuk memuat versi terbaru.',
          );
        }
        install(asData(remote!['isi']));
      }
      revision = next;
      return result;
    } catch (_) {
      install(before);
      rethrow;
    } finally {
      writing = false;
    }
  }
}
