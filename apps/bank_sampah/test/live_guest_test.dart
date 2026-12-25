import 'package:bank_sampah/app/cloud_practice.dart';
import 'package:bank_sampah/app/data.dart';
import 'package:bank_sampah/app/rust_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

void main() {
  const live = bool.fromEnvironment('QA_DEMO_TAMU');
  test(
    'dua klien Supabase tamu melihat harga, setoran, riwayat dan reset',
    () async {
      await initializeRustCore();
      SupabaseClient participant() {
        final client = SupabaseClient(
          const String.fromEnvironment('SUPABASE_URL'),
          const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
        );
        addTearDown(client.dispose);
        return client;
      }

      final room = const Uuid().v4();
      final a = CloudPractice.guest(participant(), room, joining: false);
      final b = CloudPractice.guest(participant(), room, joining: true);
      final unknown = CloudPractice.guest(
        participant(),
        const Uuid().v4(),
        joining: true,
      );
      await expectLater(unknown.open(), throwsA(isA<BankError>()));
      await a.open();
      await a.signIn('bendahara', '');
      await a.rpc('simpan_harga', {
        'material': 'kardus',
        'harga': 2000,
        'kunci': 'a',
      });
      await b.open();
      await b.signIn('petugas', '');
      final material = (await b.read(query('katalog_timbang')))
          .firstWhere((m) => m['id'] == 'kardus');
      expect(material['harga_setor'], 2000);
      final proof = await b.rpc('catat_setoran', {
        'kunci': 'b',
        'asal': 'perorangan',
        'anggota': 'ani-1',
        'baris': [
          {'material': 'kardus', 'jumlah': '2.5', 'harga_setor': 2000},
        ],
      });
      await a.open();
      expect((await a.read(query('buku:setoran'))).first['id'], proof['id']);
      await b.signOut(b.profile);
      await b.signIn('warga', '');
      expect((await b.read(query('riwayat_saya'))).first['id'], proof['id']);
      await a.signOut(a.profile);
      await a.resetPractice();
      await b.open();
      expect(
        (await b.read(query('riwayat_saya')))
            .any((d) => d['id'] == proof['id']),
        isFalse,
      );
    },
    skip: !live,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
