import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_callback_stub.dart' if (dart.library.io) 'auth_callback_io.dart';
import 'rust_core.dart';

typedef Data = Map<String, dynamic>;
typedef Query = ({String source, String? filter, int start});
const pageSize = 50;

abstract class BankStore {
  bool get demo => false;
  bool get googleEnabled => false;
  Future<bool> googleAvailable() async => googleEnabled;
  Stream<void> get signedIn => const Stream.empty();
  Future<bool> startGoogle() async => false;
  Stream<void> get signedOut => const Stream.empty();
  String? get accountEmail => null;
  Future<void> resendConfirmation(String email) async =>
      throw const BankError('Pengiriman ulang tidak tersedia.');
  Future<bool> register(String email, String password) async =>
      throw const BankError('Pendaftaran tidak tersedia.');
  Future<Data?> restore();
  Future<Data> signIn(String email, String password);
  Future<void> signOut(Data? profile);
  Future<List<Data>> read(Query query);
  Future<dynamic> rpc(String name, [Data args = const {}]);
}

final storeProvider = Provider<BankStore>(
  (ref) => throw StateError('BankStore belum siap'),
);
final readProvider = FutureProvider.autoDispose.family<List<Data>, Query>(
  (ref, query) => ref.watch(storeProvider).read(query),
);
final previewProvider = FutureProvider.autoDispose.family<Data, String>(
  (ref, period) async => asData(
    await ref.watch(storeProvider).rpc('pratinjau_laporan', {
      'periode': period,
    }),
  ),
);

class SupabaseStore extends BankStore {
  SupabaseStore(this.client);
  final SupabaseClient client;

  @override
  bool get googleEnabled => const bool.fromEnvironment('GOOGLE_LOGIN');

  @override
  Stream<void> get signedIn => client.auth.onAuthStateChange
      .where((event) => event.event == AuthChangeEvent.signedIn)
      .map((_) {});

  final _callback = AuthCallback();

  @override
  String? get accountEmail => client.auth.currentSession?.user.email;

  Future<String> _redirect() async {
    if (kIsWeb) return Uri.base.resolve(Uri.base.path).toString();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'id.merjosari.rw11.$appEnvironment://login-callback/';
    }
    try {
      return await _callback.listen((code) async {
            await client.auth.exchangeCodeForSession(code);
          }) ??
          'id.merjosari.rw11.$appEnvironment://login-callback/';
    } catch (_) {
      throw const BankError(
        'Port 3000 sedang digunakan. Tutup aplikasi lain yang memakai port itu lalu coba lagi.',
      );
    }
  }

  @override
  Future<bool> register(String email, String password) async {
    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: await _redirect(),
      );
      if (response.session != null) _callback.close();
      return response.session != null;
    } on AuthException catch (error) {
      _callback.close();
      throw BankError(errorMessage(error, registering: true));
    } catch (_) {
      _callback.close();
      rethrow;
    }
  }

  @override
  Future<void> resendConfirmation(String email) async {
    try {
      await client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: await _redirect(),
      );
    } catch (_) {
      _callback.close();
      rethrow;
    }
  }

  @override
  Future<bool> googleAvailable() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    final settings = await http
        .get(
          Uri.parse('$url/auth/v1/settings'),
          headers: const {
            'apikey': String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
          },
        )
        .timeout(const Duration(seconds: 10));
    if (settings.statusCode != 200) {
      throw const BankError('Status Google belum bisa diperiksa. Coba lagi.');
    }
    return jsonDecode(settings.body)['external']?['google'] == true;
  }

  @override
  Future<bool> startGoogle() async {
    if (!await googleAvailable()) {
      throw const BankError(
        'Login Google belum diaktifkan di Supabase RW 11. Untuk saat ini, daftar atau masuk dengan email.',
      );
    }
    try {
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: await _redirect(),
      );
      if (!launched) _callback.close();
      return launched;
    } catch (_) {
      _callback.close();
      rethrow;
    }
  }

  @override
  Stream<void> get signedOut => client.auth.onAuthStateChange
      .where((event) => event.event == AuthChangeEvent.signedOut)
      .map((_) {});

  Future<Data> _profile() async {
    final profile = asData(await rpc('konteks_akun'));
    if (profile['id'] != client.auth.currentUser?.id ||
        !const {'warga', 'petugas', 'bendahara'}.contains(profile['peran'])) {
      throw const BankError(
        'Profil RW belum terhubung. Hubungi pengurus untuk mencocokkan akun.',
      );
    }
    return profile;
  }

  @override
  Future<Data?> restore() async =>
      client.auth.currentSession == null ? null : _profile();

  @override
  Future<Data> signIn(String email, String password) async {
    _callback.close();
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return _profile();
  }

  @override
  Future<void> signOut(Data? profile) async {
    _callback.close();
    try {
      if (profile != null) await clearDraft(profile['id'] as String);
    } finally {
      await client.auth.signOut(scope: SignOutScope.local);
    }
  }

  @override
  Future<List<Data>> read(Query query) async {
    final (source: source, filter: filter, start: start) = query;
    if (source == 'katalog_timbang') return rows(await rpc(source));
    if (source.startsWith('buku:')) {
      return rows(
        await rpc('buku', {
          'halaman': source.substring(5),
          'periode': filter,
          'mulai': start,
        }),
      );
    }
    if (source == 'riwayat_saya') {
      var request = client.from(source).select();
      if (filter != null) {
        final month = DateTime.parse(filter);
        request = request
            .gte('waktu', jakartaWire(month))
            .lt('waktu', jakartaWire(DateTime(month.year, month.month + 1)));
      }
      final result = await request
          .order('waktu')
          .order('id', ascending: true)
          .range(start, start + pageSize - 1);
      return result.map((row) => asData(row['bukti'])).toList();
    }
    final (column, ascending) = switch (source) {
      'jadwal_publik' => ('mulai', true),
      'laporan_publik' => ('periode', false),
      'berita_publik' => ('tanggal', false),
      _ => ('nama', true),
    };
    return rows(
      await client
          .from(source)
          .select()
          .order(column, ascending: ascending)
          .range(start, start + pageSize - 1),
    );
  }

  @override
  Future<dynamic> rpc(String name, [Data args = const {}]) async =>
      await client.rpc(name, params: args).timeout(const Duration(seconds: 15));
}

const portalUrl = String.fromEnvironment('PUBLIC_PORTAL_URL');
const appEnvironment = String.fromEnvironment('APP_ENV', defaultValue: 'demo');

Data asData(dynamic value) => Map<String, dynamic>.from(value as Map);
List<Data> rows(dynamic value) =>
    (value as List? ?? const []).map(asData).toList();
String str(dynamic value) => value?.toString() ?? '';
Query query(String source, {String? filter, int start = 0}) =>
    (source: source, filter: filter, start: start);

String? normalizeQuantity(
  String raw,
  int precision, {
  bool allowZero = false,
}) => rustCore<String?>('normalize', {
  'value': raw,
  'precision': precision,
  'allow_zero': allowZero,
});

String quantity(dynamic value) =>
    rustCore<String>('format', {'value': str(value)});

String rupiah(dynamic value) => 'Rp${quantity(value ?? 0)}';
String hargaLabel(Data row) => row['harga_setor'] == null
    ? 'Harga setor belum ditetapkan'
    : 'Harga setor ${rupiah(row['harga_setor'])}/${row['satuan']}';

String nilaiSetoran(List<Data> detail) {
  if (detail.isEmpty || detail.any((r) => r['harga_setor'] == null)) {
    return 'Nilai belum lengkap • ada harga yang belum ditetapkan';
  }
  var total = BigInt.zero;
  for (final row in detail) {
    final weight = BigInt.from(
      rustCore<int>('milli', {'value': str(row['jumlah'])}),
    );
    total +=
        (weight * BigInt.parse(str(row['harga_setor'])) + BigInt.from(500)) ~/
        BigInt.from(1000);
  }
  return 'Nilai setoran ${rupiah(total.toString())}';
}

String two(int n) => n.toString().padLeft(2, '0');

const months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];
const weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

DateTime wibNow() => DateTime.now().toUtc().add(const Duration(hours: 7));
DateTime? wibDate(dynamic raw) {
  final value = str(raw);
  final date = DateTime.tryParse(value);
  if (date == null) return null;
  return value.length <= 10 ? date : date.toUtc().add(const Duration(hours: 7));
}

String dateIso(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String jakartaWire(DateTime d, [int hour = 0, int minute = 0]) =>
    '${dateIso(d)}T${two(hour)}:${two(minute)}:00+07:00';
String monthIso(DateTime d) => '${d.year}-${two(d.month)}-01';
String monthLabel(dynamic value) {
  final date = wibDate(value);
  return date == null ? '—' : '${months[date.month - 1]} ${date.year}';
}

String dateLabel(dynamic value, {bool withTime = false, bool weekday = false}) {
  final d = wibDate(value);
  if (d == null) return '—';
  final day = '${d.day} ${months[d.month - 1]} ${d.year}';
  return '${weekday ? '${weekdays[d.weekday - 1]}, ' : ''}$day${withTime ? ' · ${two(d.hour)}.${two(d.minute)} WIB' : ''}';
}

String statusLabel(dynamic status) => switch (status) {
  'sah' => 'Sah',
  'belum' => 'Belum dibayar',
  'sebagian' => 'Sebagian',
  'lunas' => 'Lunas',
  'menunggu' => 'Menunggu pemeriksaan',
  'disetujui' => 'Disetujui',
  'ditolak' => 'Ditolak',
  'terjadwal' => 'Terjadwal',
  'ditunda' => 'Ditunda',
  'selesai' => 'Selesai',
  'draf' => 'Draf',
  _ => str(status),
};

class BankError implements Exception {
  const BankError(this.message);
  final String message;
  @override
  String toString() => message;
}

String errorMessage(Object error, {bool registering = false}) {
  if (error is TimeoutException ||
      error is AuthRetryableFetchException ||
      error is http.ClientException) {
    return 'Koneksi ke server terputus. Periksa jaringan dan coba lagi.';
  }
  if (error is BankError) return error.message;
  if (error is AuthException) {
    return switch (error.code) {
      'invalid_credentials' => 'Email atau kata sandi salah.',
      'weak_password' => 'Gunakan kata sandi yang lebih kuat.',
      'email_address_invalid' => 'Periksa kembali alamat email Anda.',
      'signup_disabled' || 'email_provider_disabled' =>
        'Pendaftaran email belum dibuka. Hubungi pengurus RW 11.',
      'validation_failed' =>
        'Periksa isian email dan kata sandi lalu coba lagi.',
      'request_timeout' => 'Waktu tunggu habis. Periksa koneksi dan coba lagi.',
      'captcha_failed' => 'Verifikasi keamanan gagal. Hubungi pengurus untuk memeriksa pengaturan pendaftaran.',
      'provider_disabled' || 'oauth_provider_not_supported' =>
        'Login Google belum diaktifkan. Gunakan email dan kata sandi.',
      'over_email_send_rate_limit' || 'over_request_rate_limit' =>
        'Terlalu banyak permintaan. Tunggu beberapa menit lalu coba lagi.',
      'user_already_exists' || 'email_exists' =>
        'Coba masuk dengan email yang sama. Tidak perlu daftar ulang.',
      'email_not_confirmed' => 'Email belum terkonfirmasi. Buka tautan terbaru atau kirim ulang email konfirmasi.',
      'otp_expired' ||
      'flow_state_expired' ||
      'flow_state_not_found' ||
      'bad_code_verifier' => 'Tautan sudah dipakai atau kedaluwarsa. Coba masuk dengan kata sandi. Jika belum terkonfirmasi, kirim ulang email.',
      'email_address_not_authorized' => 'Pengiriman email masih terbatas untuk tim proyek. Pengurus perlu mengaktifkan layanan email untuk warga.',
      'unexpected_failure' when error.message.toLowerCase().contains('email') =>
        'Server gagal mengirim email. Coba lagi nanti atau hubungi pengurus.',
      _ when error.statusCode == '429' =>
        'Terlalu banyak permintaan. Tunggu sebelum mencoba lagi.',
      _ when error.statusCode == '500' || error.statusCode == '503' =>
        'Server akun sedang bermasalah. Coba lagi nanti atau hubungi pengurus.',
      _ when registering => 'Pendaftaran belum berhasil. Periksa email dan kata sandi. Jika sudah punya akun, pilih Masuk.',
      _ => 'Masuk belum berhasil. Periksa email dan kata sandi atau hubungi pengurus.',
    };
  }
  if (error is PostgrestException) {
    if (error.code == 'PGRST202' && error.message.contains('konteks_akun')) {
      return 'Layanan pemeriksaan peran RW belum tersedia. Akun sudah masuk. Pengurus perlu memeriksa konfigurasi database.';
    }
    if (const ['PT400', 'PT403', 'PT404', 'PT409'].contains(error.code)) {
      return error.message;
    }
    if (error.code == 'PGRST202') {
      return 'Layanan data RW belum tersedia. Hubungi pengurus untuk memeriksa konfigurasi Supabase.';
    }
    if (error.code == 'PGRST301') return 'Sesi telah berakhir. Masuk kembali.';
  }
  return 'Layanan belum merespons. Periksa koneksi lalu coba lagi.';
}

String draftKey(String owner) => 'setoran.pilot.$owner';
Future<Data?> loadDraft(String owner) async {
  final encoded = await SharedPreferencesAsync().getString(draftKey(owner));
  return encoded == null ? null : asData(jsonDecode(encoded));
}

Future<void> saveDraft(String owner, Data draft) =>
    SharedPreferencesAsync().setString(draftKey(owner), jsonEncode(draft));
Future<void> clearDraft(String owner) =>
    SharedPreferencesAsync().remove(draftKey(owner));
