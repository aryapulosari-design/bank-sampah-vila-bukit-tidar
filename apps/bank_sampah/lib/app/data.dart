import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'rust_core.dart';

typedef Data = Map<String, dynamic>;
typedef Query = ({String source, String? filter, int start});
const pageSize = 50;

abstract class BankStore {
  bool get demo => false;
  bool get googleEnabled => false;
  Stream<void> get signedIn => const Stream.empty();
  Future<bool> startGoogle() async => false;
  Stream<void> get signedOut => const Stream.empty();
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

  @override
  Future<bool> startGoogle() => client.auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: kIsWeb
        ? Uri.base.resolve(Uri.base.path).toString()
        : 'id.merjosari.rw11.$appEnvironment://login-callback/',
  );

  @override
  Stream<void> get signedOut => client.auth.onAuthStateChange
      .where((event) => event.event == AuthChangeEvent.signedOut)
      .map((_) {});

  @override
  Future<Data?> restore() async => client.auth.currentSession == null
      ? null
      : asData(await rpc('konteks_akun'));

  @override
  Future<Data> signIn(String email, String password) async {
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return asData(await rpc('konteks_akun'));
  }

  @override
  Future<void> signOut(Data? profile) async {
    try {
      if (profile != null) await clearDraft(profile['id'] as String);
    } finally {
      await client.auth.signOut(scope: SignOutScope.local);
    }
  }

  @override
  Future<List<Data>> read(Query query) async {
    final (source: source, filter: filter, start: start) = query;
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

String errorMessage(Object error) {
  if (error is BankError) return error.message;
  if (error is AuthException) {
    return switch (error.code) {
      'invalid_credentials' => 'Email atau kata sandi salah.',
      'email_not_confirmed' => 'Konfirmasi email sebelum masuk.',
      _ => 'Sesi masuk tidak tersedia. Coba lagi atau hubungi pengurus.',
    };
  }
  if (error is PostgrestException) {
    if (const ['PT400', 'PT403', 'PT404', 'PT409'].contains(error.code)) {
      return error.message;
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
