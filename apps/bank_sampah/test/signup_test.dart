import 'dart:convert';

import 'package:bank_sampah/app/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Memory extends GotrueAsyncStorage {
  final data = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => data[key];
  @override
  Future<void> removeItem({required String key}) async {
    data.remove(key);
  }

  @override
  Future<void> setItem({required String key, required String value}) async {
    data[key] = value;
  }
}

void main() {
  test('Daftar dan kirim ulang memakai callback aplikasi Android', () async {
    final paths = <String>[];
    final client = SupabaseClient(
      'https://bank.example.test',
      'test-key',
      authOptions: AuthClientOptions(
        autoRefreshToken: false,
        pkceAsyncStorage: _Memory(),
      ),
      httpClient: MockClient((req) async {
        paths.add(req.url.path);
        expect(
          req.url.queryParameters['redirect_to'],
          'id.merjosari.rw11.$appEnvironment://login-callback/',
        );
        final data = jsonDecode(req.body);
        expect(data['email'], 'qa@example.test');
        final signup = req.url.path.endsWith('/signup');
        if (signup) {
          expect(
            data['code_challenge_method'].toString().toLowerCase(),
            's256',
          );
          expect(data['code_challenge'], isNotEmpty);
        } else {
          expect(data['type'], 'signup');
        }
        return http.Response(
          jsonEncode(
            signup ? {'id': 'test-user', 'email': 'qa@example.test'} : {},
          ),
          200,
          request: req,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    addTearDown(client.dispose);
    final store = SupabaseStore(client);
    expect(await store.register(' qa@example.test ', 'uji-lokal'), isFalse);
    await store.resendConfirmation(' qa@example.test ');
    expect(paths, ['/auth/v1/signup', '/auth/v1/resend']);
    expect(store.accountEmail, isNull);
  });
  const address = 'qa@example.test';
  for (final entry in {
    'email_provider_disabled': 'Pendaftaran email',
    'email_address_not_authorized': 'pengiriman email',
    'over_email_send_rate_limit': 'Terlalu banyak',
    'email_exists': 'masuk',
    'request_timeout': 'waktu',
    'validation_failed': 'isian',
    'unrecognized': 'Pendaftaran',
  }.entries) {
    test(
      'register APK menangani ${entry.key} tanpa membocorkan data',
      () async {
        final client = SupabaseClient(
          'https://bank.example.test',
          'test-key',
          authOptions: AuthClientOptions(
            autoRefreshToken: false,
            pkceAsyncStorage: _Memory(),
          ),
          httpClient: MockClient((req) async {
            expect(req.url.path, '/auth/v1/signup');
            return http.Response(
              jsonEncode({
                'error_code': entry.key,
                'msg': 'error $address',
                'code': 422,
              }),
              422,
              request: req,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        addTearDown(client.dispose);
        final store = SupabaseStore(client);
        try {
          await store.register(address, 'uji-lokal');
          fail('Harus ditolak');
        } on Exception catch (e) {
          final text = errorMessage(e);
          expect(text.toLowerCase(), contains(entry.value.toLowerCase()));
          expect(text, isNot(contains(address)));
          expect(text, isNot(contains('Sesi masuk tidak tersedia')));
        }
        expect(store.accountEmail, isNull);
      },
    );
  }
}
