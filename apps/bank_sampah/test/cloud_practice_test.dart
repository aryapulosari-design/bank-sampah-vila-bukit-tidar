import 'dart:convert';

import 'package:bank_sampah/app/cloud_practice.dart';
import 'package:bank_sampah/app/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('SDK latihan hanya menulis dokumen sendiri, memuat ulang dan menolak konflik', () async {
    const id = 'ab7f2981-fe38-4261-b40e-c4f7999f32ed';
    Data? doc;
    final methods = <String>[];
    final transport = MockClient((request) async {
      http.Response reply(Object body, [int code = 200]) => http.Response(
        jsonEncode(body),
        code,
        request: request,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
      if (request.url.path == '/auth/v1/token') {
        return reply({
          'access_token': 'local-test-session',
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'local-test-refresh',
          'user': {
            'id': id,
            'email': 'uji@example.test',
            'aud': 'authenticated',
          },
        });
      }
      expect(request.url.path, '/rest/v1/latihan_saya');
      expect(request.headers['authorization'], 'Bearer local-test-session');
      methods.add(request.method);
      if (request.method == 'POST') {
        doc = asData(jsonDecode(request.body));
        expect(doc!['pemilik'], id);
        return http.Response('', 201, request: request);
      }
      expect(request.url.queryParameters['pemilik'], 'eq.$id');
      if (request.method == 'PATCH') {
        if (request.url.queryParameters['revisi'] != 'eq.${doc!['revisi']}') {
          return reply({
            'code': 'PGRST116',
            'details': 'The result contains 0 rows',
            'message': 'No rows',
          }, 406);
        }
        doc!.addAll(asData(jsonDecode(request.body)));
        return reply({'revisi': doc!['revisi']});
      }
      expect(request.method, 'GET');
      return reply([if (doc != null) doc!]);
    });
    final client = SupabaseClient(
      'https://bank.example.test',
      'local-key',
      httpClient: transport,
    );
    addTearDown(client.dispose);
    await client.auth.signInWithPassword(
      email: 'uji@example.test',
      password: 'uji-lokal',
    );
    final practice = CloudPractice.forAccount(client);
    await practice.open();
    await practice.signIn('bendahara', '');
    await practice.rpc('simpan_jadwal', {
      'kunci': 'a',
      'lokasi': 'RW 11',
      'status': 'terjadwal',
    });
    final parallel = CloudPractice.forAccount(client);
    await parallel.open();
    await parallel.signIn('bendahara', '');
    expect(parallel.schedules.first['lokasi'], 'RW 11');
    await practice.rpc('simpan_harga', {
      'kunci': 'b',
      'material': 'kardus',
      'harga': 2000,
    });
    await expectLater(
      parallel.rpc('simpan_harga', {
        'kunci': 'c',
        'material': 'kardus',
        'harga': 1,
      }),
      throwsA(isA<BankError>()),
    );
    await parallel.open();
    expect(
      parallel.catalog.firstWhere((m) => m['id'] == 'kardus')['harga_setor'],
      2000,
    );
    expect(methods, [
      'GET',
      'POST',
      'GET',
      'PATCH',
      'GET',
      'GET',
      'PATCH',
      'PATCH',
      'GET',
      'GET',
    ]);
  });

  test(
    'reset menghapus perubahan tiga peran tanpa menimpa revisi baru',
    () async {
      Data? saved;
      CloudPractice device() =>
          CloudPractice(() async => saved, (previous, doc) async {
            if (previous != saved?['revisi']) throw const BankError('konflik');
            saved = doc;
          });
      final a = device(), b = device();
      await a.open();
      await b.open();
      await a.signIn('bendahara', '');
      await a.rpc('simpan_jadwal', {
        'kunci': 'u',
        'lokasi': 'Hanya latihan',
        'status': 'terjadwal',
      });
      await expectLater(a.resetPractice(), throwsA(isA<BankError>()));
      await expectLater(b.resetPractice(), throwsA(isA<BankError>()));
      await b.signIn('warga', '');
      expect(b.schedules.first['lokasi'], 'Hanya latihan');
      await a.signOut(a.profile);
      await a.resetPractice();
      await b.signOut(b.profile);
      await b.signIn('petugas', '');
      expect(b.schedules.any((s) => s['lokasi'] == 'Hanya latihan'), isFalse);
      expect(b.requests, isEmpty);
      expect(b.revision, a.revision);
    },
  );

  test('kegagalan membuka ruang tidak membuat sesi lokal', () async {
    final practice = CloudPractice(
      () async => null,
      (_, _) async => throw const BankError('Supabase tidak terjangkau'),
    );
    await expectLater(practice.signIn('warga', ''), throwsA(isA<BankError>()));
    expect(practice.profile, isNull);
    expect(practice.revision, isNull);
  });

  test(
    'dua perangkat membuka latihan pertama bersamaan, data awal tetap satu',
    () async {
      Data? saved;
      final first = CloudPractice(
        () async => saved,
        (_, doc) async => saved = doc,
      );
      await first.open();
      var reads = 0;
      final second = CloudPractice(
        () async => reads++ == 0 ? null : saved,
        (_, _) async => throw const BankError('sudah ada'),
      );
      await second.open();
      expect(second.revision, first.revision);
      expect(second.deposits, first.deposits);
    },
  );
}
