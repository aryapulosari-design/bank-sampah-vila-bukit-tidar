import 'dart:convert';

import 'package:bank_sampah/app/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const email = 'warga@example.test';
  const id = 'ab7f2981-fe38-4261-b40e-c4f7999f32ed';
  for (final scenario in [
    'belum dikonfirmasi',
    'peran belum tersedia',
    'profil berbeda',
    'warga',
  ]) {
    test('Supabase Auth dan peran RW | $scenario', () async {
      final requests = <String>[];
      final httpClient = MockClient((request) async {
        requests.add(request.url.path);
        http.Response reply(Object body, [int status = 200]) => http.Response(
          jsonEncode(body),
          status,
          request: request,
          headers: {'content-type': 'application/json'},
        );
        switch (request.url.path) {
          case '/auth/v1/token':
            expect(request.url.queryParameters['grant_type'], 'password');
            expect(jsonDecode(request.body)['email'], email);
            if (scenario == 'belum dikonfirmasi') {
              return reply({
                'code': 400,
                'error_code': 'email_not_confirmed',
                'msg': 'Email not confirmed',
              }, 400);
            }
            return reply({
              'access_token': 'local-test-session',
              'token_type': 'bearer',
              'expires_in': 3600,
              'refresh_token': 'local-test-refresh',
              'user': {'id': id, 'email': email, 'aud': 'authenticated'},
            });
          case '/rest/v1/rpc/konteks_akun':
            expect(
              request.headers['authorization'],
              'Bearer local-test-session',
            );
            if (scenario == 'peran belum tersedia') {
              return reply({
                'code': 'PGRST202',
                'message': 'Missing public.konteks_akun',
              }, 404);
            }
            return reply({
              'id': scenario == 'profil berbeda' ? 'other-id' : id,
              'peran': 'warga',
              'nama': 'Warga',
            });
          case '/auth/v1/logout':
            return http.Response('', 204);
          default:
            fail('Permintaan tak terduga: ${request.url.path}');
        }
      });
      final client = SupabaseClient(
        'https://bank.example.test',
        'test-key',
        httpClient: httpClient,
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(client.dispose);
      final store = SupabaseStore(client);
      expect(await store.restore(), isNull);
      final login = store.signIn(' $email ', 'uji-lokal');
      if (scenario == 'belum dikonfirmasi') {
        await expectLater(
          login,
          throwsA(
            isA<AuthException>().having(
              (error) => errorMessage(error),
              'arahan',
              contains('kirim ulang'),
            ),
          ),
        );
        expect(store.accountEmail, isNull);
        expect(requests, ['/auth/v1/token']);
        return;
      }
      if (scenario == 'peran belum tersedia') {
        await expectLater(
          login,
          throwsA(
            isA<PostgrestException>().having(
              (error) => errorMessage(error),
              'status',
              contains('Akun sudah masuk'),
            ),
          ),
        );
      } else if (scenario == 'profil berbeda') {
        await expectLater(login, throwsA(isA<BankError>()));
      } else {
        expect((await login)['peran'], 'warga');
        expect((await store.restore())?['id'], id);
      }
      expect(store.accountEmail, email);
      await store.signOut(null);
      expect(store.accountEmail, isNull);
      expect(requests.last, '/auth/v1/logout');
    });
  }
}
