import 'dart:async';

import 'package:bank_sampah/app/data.dart';
import 'package:bank_sampah/app/demo.dart';
import 'package:bank_sampah/app/cloud_practice.dart';
import 'package:bank_sampah/app/rust_core.dart';
import 'package:bank_sampah/app/theme.dart';
import 'package:bank_sampah/features/anggota/resident.dart';
import 'package:bank_sampah/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Uji formulir akun tanpa menghubungi Auth atau menyimpan kredensial nyata.
class _AkunUji extends DemoStore {
  @override
  bool get demo => false;

  @override
  Future<Data> signIn(String email, String password) async {
    if (email != 'warga@example.test' || password != 'uji-lokal') {
      throw const BankError('Email atau kata sandi salah.');
    }
    return super.signIn('warga', '');
  }
}

class _AkunLatihan extends _AkunUji {
  @override
  String? get accountEmail => profile == null ? null : 'warga@example.test';
}

class _Pendaftaran extends _AkunUji {
  String? registered;
  String? resent;

  @override
  Future<void> resendConfirmation(String email) async {
    resent = email;
  }

  @override
  bool get googleEnabled => true;

  @override
  Future<bool> register(String email, String password) async {
    registered = email;
    return false;
  }
}

class _TanpaAkses extends _AkunUji {
  int writes = 0;
  @override
  Future<dynamic> rpc(String name, [Data args = const {}]) async {
    writes++;
    throw const BankError('Latihan mengakses buku RW');
  }

  @override
  String? accountEmail = 'warga@example.test';

  @override
  Future<Data?> restore() async =>
      throw const BankError('Peran RW belum aktif.');

  @override
  Future<void> signOut(Data? profile) async {
    accountEmail = null;
  }
}

class _GoogleUji extends _AkunUji {
  final callbacks = StreamController<void>.broadcast();
  bool launched = false;
  bool allowed = false;

  @override
  bool get googleEnabled => true;

  @override
  Stream<void> get signedIn => callbacks.stream;

  @override
  Future<bool> startGoogle() async => launched = true;

  @override
  Future<Data?> restore() async {
    if (!launched) return null;
    if (!allowed) throw const BankError('Akun belum terdaftar di RW.');
    return super.signIn('warga@example.test', 'uji-lokal');
  }
}

class _BukuWarga extends DemoStore {
  @override
  Future<dynamic> rpc(String name, [Data args = const {}]) async {
    if (name != 'baca_rw') return super.rpc(name, args);
    return {
      'jurnal': [
        {'tabungan': 20000},
        {'tabungan': 10500},
        {'tabungan': -10000},
      ],
      'bukti': [
        for (final status in ['Menunggu Verifikasi', 'Disahkan', 'Dibatalkan'])
          {
            'status': status,
            'baris': [
              {'nilai': 1500},
            ],
          },
      ],
    };
  }
}

class _ProviderUji extends _Pendaftaran {
  bool active = false;
  @override
  Future<bool> googleAvailable() async => active;
}

void main() {
  testWidgets('Google nonaktif lalu status diperbarui', (tester) async {
    final store = _ProviderUji();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Google belum aktif. Gunakan email.'), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsNothing);
    store.active = true;
    final button = find.text('Cek lagi');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Masuk dengan Google'), findsOneWidget);
  });

  testWidgets('Akun tanpa peran dapat membuka daftar tanpa data transaksi', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(_TanpaAkses())],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    final daftar = find.text('11 jenis sampah RW 11');
    await tester.ensureVisible(daftar);
    await tester.tap(daftar);
    await tester.pumpAndSettle();
    expect(find.text('Duplek'), findsOneWidget);
    expect(find.text('Mainan'), findsOneWidget);
    expect(find.text('kg'), findsNWidgets(11));
    expect(find.textContaining('Rp'), findsNothing);
  });
  setUpAll(initializeRustCore);
  testWidgets('demo tamu tanpa email, gabung lewat kode dan muat ulang di HP', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const code = '4bd54537-053f-4e1a-8e8d-8fb4efe381bf';
    final account = _AkunUji();
    Data? state;
    var reads = 0;
    final invites = <String?>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(account),
          guestFactoryProvider.overrideWithValue((invite) async {
            invites.add(invite);
            return CloudPractice(
              () async {
                reads++;
                return state;
              },
              (previous, doc) async {
                state = doc;
              },
              guestCode: code,
              joining: invite != null,
            );
          }),
        ],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('Buka Demo').hitTestable(), findsOneWidget);
    await tap('Buka Demo');
    expect(find.text('Demo • Supabase'), findsOneWidget);
    expect(find.text('Salin kode demo'), findsOneWidget);
    expect(account.profile, isNull);
    await tap('Petugas timbang');
    final before = reads;
    await tester.tap(find.byTooltip('Muat ulang demo'));
    await tester.pumpAndSettle();
    expect(reads, greaterThan(before));
    await tester.tap(find.byTooltip('Kembali ke akun asli'));
    await tester.pumpAndSettle();
    await tap('Gabung dengan kode demo');
    await tap('Gabung');
    expect(find.text('Periksa kode dari pembuat demo.'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      code,
    );
    await tap('Gabung');
    expect(invites, [null, code]);
    await tap('Bendahara');
    expect(find.text('Ringkasan operasional'), findsOneWidget);
    expect(account.profile, isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets('masuk ke latihan dari formulir email memuat ruang pribadi', (
    tester,
  ) async {
    final account = _AkunLatihan();
    Data? document;
    final cloud = CloudPractice(() async => document, (previous, next) async {
      document = next;
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(account),
          practiceFactoryProvider.overrideWithValue(() => cloud),
        ],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'warga@example.test');
    await tester.enterText(fields.last, 'uji-lokal');
    final action = find.text('Masuk ke latihan Supabase');
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Latihan • Supabase'), findsOneWidget);
    expect(find.text('Pilih peran'), findsOneWidget);
    expect(document?['revisi'], isNotNull);
    await tester.tap(find.byTooltip('Kembali ke akun asli'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Ani!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('latihan Supabase terpisah, harga terkunci dan setoran terbaca lintas peran', () async {
    Data? doc;
    var offline = false;
    Future<CloudPractice> open() async {
      final practice = CloudPractice(() async => doc, (
        previous,
        document,
      ) async {
        if (offline) throw const BankError('putus');
        expect(previous, doc?['revisi']);
        doc = document;
      });
      await practice.open();
      return practice;
    }

    final a = await open();
    await a.signIn('bendahara', '');
    await a.rpc('simpan_harga', {
      'material': 'kardus',
      'harga': 2000,
      'kunci': '1',
    });
    await a.signOut(a.profile);
    await a.signIn('petugas', '');
    expect(
      (await a.read(query('katalog_timbang')))
          .firstWhere((r) => r['id'] == 'kardus')['harga_setor'],
      2000,
    );
    await expectLater(
      a.rpc('simpan_harga', {'material': 'kardus', 'harga': 10, 'kunci': '2'}),
      throwsA(isA<BankError>()),
    );
    final args = {
      'kunci': '3',
      'asal': 'perorangan',
      'anggota': 'ani-1',
      'baris': [
        {'material': 'kardus', 'jumlah': '2.5', 'harga_setor': 2000},
      ],
    };
    final proof = await a.rpc('catat_setoran', args);
    final b = await open();
    await b.signIn('petugas', '');
    expect(await b.rpc('catat_setoran', args), proof);
    await b.signOut(b.profile);
    await b.signIn('bendahara', '');
    await b.rpc('simpan_harga', {
      'material': 'kardus',
      'harga': 3000,
      'kunci': '4',
    });
    final book = await b.read(query('buku:setoran'));
    expect(book.where((d) => d['id'] == proof['id']).length, 1);
    expect(nilaiSetoran(rows(book.first['baris'])), 'Nilai setoran Rp5.000');
    await b.rpc('simpan_jadwal', {
      'kunci': '6',
      'lokasi': 'Depo latihan bersama',
      'status': 'terjadwal',
    });
    await a.signOut(a.profile);
    await a.signIn('warga', '');
    expect(
      (await a.read(query('jadwal_publik'))).first['lokasi'],
      'Depo latihan bersama',
    );
    expect((await a.read(query('riwayat_saya'))).first['id'], proof['id']);
    offline = true;
    await expectLater(
      b.rpc('simpan_jadwal', {
        'kunci': '5',
        'lokasi': 'uji',
        'status': 'terjadwal',
      }),
      throwsA(isA<BankError>()),
    );
    expect(b.schedules.where((s) => s['lokasi'] == 'uji'), isEmpty);
  });

  testWidgets('daftar pada HP memeriksa sandi dan menunggu konfirmasi', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _Pendaftaran();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('Belum punya akun? Daftar');
    expect(find.text('Daftar dengan Google'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'warga@example.test');
    await tester.enterText(fields.at(1), 'uji-lokal');
    await tester.enterText(fields.last, 'berbeda');
    await tap('Buat akun');
    expect(find.text('Kata sandi tidak sama.'), findsOneWidget);
    expect(store.registered, isNull);
    await tester.enterText(fields.last, 'uji-lokal');
    await tap('Buat akun');
    expect(store.registered, 'warga@example.test');
    expect(find.textContaining('Kirim ulang dalam'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    await tester.enterText(fields.first, 'siti @example.test');
    await tap('Kirim ulang email konfirmasi');
    expect(store.resent, isNull);
    await tester.enterText(fields.first, 'siti.sampah@example.test');
    await tap('Kirim ulang email konfirmasi');
    expect(store.resent, 'siti.sampah@example.test');
    expect(find.textContaining('Kirim ulang dalam'), findsOneWidget);
    expect(find.textContaining('Jika akun belum dikonfirmasi'), findsOneWidget);
    expect(find.text('Masuk ke akun Anda'), findsOneWidget);
    expect(tester.widget<TextField>(fields.last).controller!.text, isEmpty);
    expect(store.profile, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final role in ['Warga', 'Petugas timbang', 'Bendahara']) {
    testWidgets('latihan $role tetap terpisah dari akun RW', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final online = _TanpaAkses();
      Data? doc;
      CloudPractice createPractice() =>
          CloudPractice(() async => doc, (previous, document) async {
            expect(previous, doc?['revisi']);
            doc = document;
          });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeProvider.overrideWithValue(online),
            practiceFactoryProvider.overrideWithValue(createPractice),
          ],
          child: const BankApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Berhasil masuk'), findsOneWidget);
      for (final label in ['Coba dengan akun latihan', role]) {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(find.text('Simulasi'), findsOneWidget);
      expect(find.text('Latihan • Supabase'), findsOneWidget);
      expect(doc?['revisi'], isNotNull);
      expect(find.text('Pilih peran'), findsNothing);
      if (role == 'Warga') expect(find.text('Halo, Ani!'), findsOneWidget);
      if (role == 'Bendahara') {
        await tester.tap(find.byTooltip('Buka navigasi'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Jadwal & berita'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Jadwal & berita'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tambah jadwal'));
        await tester.pumpAndSettle();
        final fields = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        );
        await tester.enterText(fields.first, 'RW 11');
        await tester.enterText(fields.last, 'jam 12.00');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        expect(find.text('Atur jam di tombol WIB di bawah.'), findsOneWidget);
        await tester.enterText(fields.last, 'Sekretariat');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();
        expect(online.writes, 0);
        expect(doc!['isi']['jadwal'][0]['lokasi'], 'RW 11');
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('RW 11'), findsOneWidget);
        // Let the save snackbar clear the bottom of the drawer on 360px screens.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Buka navigasi'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Keluar'));
        await tester.pumpAndSettle();
        for (final choice in ['Batal', 'Ya, atur ulang']) {
          final reset = find.text('Atur ulang latihan');
          await tester.ensureVisible(reset);
          await tester.pumpAndSettle();
          await tester.tap(reset);
          await tester.pumpAndSettle();
          await tester.tap(find.text(choice));
          await tester.pumpAndSettle();
          final saved = rows(doc!['isi']['jadwal']);
          expect(
            saved.any((row) => row['lokasi'] == 'RW 11'),
            choice == 'Batal',
          );
          expect(online.writes, 0);
        }
        expect(
          find.text('Latihan kembali ke data awal. Buku RW tetap utuh.'),
          findsOneWidget,
        );
      }
      expect(online.profile, isNull);
      await tester.tap(find.byTooltip('Kembali ke akun asli'));
      await tester.pumpAndSettle();
      expect(find.text('Berhasil masuk'), findsOneWidget);
      expect(find.text('Peran RW belum aktif.'), findsOneWidget);
      expect(online.accountEmail, 'warga@example.test');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('akun tanpa peran hanya dapat memeriksa akses atau keluar', (
    tester,
  ) async {
    final store = _TanpaAkses();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Peran RW belum aktif.'), findsOneWidget);
    expect(find.text('Periksa akses'), findsOneWidget);
    expect(find.text('Halo, Ani!'), findsNothing);
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk ke akun Anda'), findsOneWidget);
  });

  testWidgets('Google tetap memerlukan peran RW yang sah', (tester) async {
    final store = _GoogleUji();
    addTearDown(store.callbacks.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.text('Masuk dengan Google');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(store.launched, isTrue);
    expect(find.text('Halo, Ani!'), findsNothing);
    store.callbacks.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Akun belum terdaftar di RW.'), findsOneWidget);
    expect(find.text('Halo, Ani!'), findsNothing);
    store.allowed = true;
    store.callbacks.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Halo, Ani!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('form akun, gagal masuk, masuk warga, dan keluar pada 360 px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _AkunUji();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(store)],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    Future<void> tekan(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    expect(find.text('Pilih peran'), findsNothing);
    expect(find.text('Masuk dengan Google'), findsNothing);
    expect(tester.widget<TextField>(fields.last).obscureText, isTrue);
    await tekan('Masuk ke latihan Supabase');
    expect(find.text('Pilih peran'), findsNothing);
    expect(
      find.text('Isi email dan kata sandi untuk masuk ke latihan Supabase.'),
      findsOneWidget,
    );
    await tekan('Masuk');
    expect(find.text('Masukkan alamat email.'), findsOneWidget);
    await tester.enterText(fields.first, 'warga@example.test');
    await tester.enterText(fields.last, 'salah');
    await tekan('Masuk');
    expect(find.text('Email atau kata sandi salah.'), findsOneWidget);
    expect(store.profile, isNull);
    await tester.enterText(fields.last, 'uji-lokal');
    await tekan('Masuk');
    expect(find.text('Halo, Ani!'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Akun'),
      ),
    );
    await tester.pumpAndSettle();
    await tekan('Keluar');
    expect(store.profile, isNull);
    expect(find.text('Masuk ke akun Anda'), findsOneWidget);
    expect(tester.widget<TextField>(fields.last).controller!.text, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saldo warga memisahkan setoran yang belum sah', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(_BukuWarga())],
        child: const MaterialApp(home: Scaffold(body: SaldoWarga('siti'))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rp20.500'), findsOneWidget);
    expect(find.text('Menunggu verifikasi · Rp1.500'), findsOneWidget);
  });

  test('jumlah menerima koma WIB dan menolak presisi yang berlebih', () {
    expect(normalizeQuantity('2,5', 2), '2.5');
    expect(normalizeQuantity('0', 3), isNull);
    expect(normalizeQuantity('-2', 3), isNull);
    expect(normalizeQuantity('0,001', 2), isNull);
    expect(rupiah('9007199254740993'), 'Rp9.007.199.254.740.993');
  });

  testWidgets(
    'setoran Ani dapat dikonfirmasi ulang dengan kunci yang sama saat katalog gagal',
    (tester) async {
      final store = _InterruptedDepositStore();
      final initialDeposits = store.deposits.length;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 950);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(store)],
          child: const BankApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Petugas timbang'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, 'Ani');
      await tester.tap(find.byTooltip('Cari anggota'));
      await tester.pumpAndSettle();
      expect(find.text('RT 12 · KL-002'), findsOneWidget);
      await tester.tap(find.text('RT 10 · KL-001'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Material'));
      await tester.tap(find.text('Material'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kardus · kg').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, '2,5');
      await tester.ensureVisible(find.text('Periksa setoran'));
      await tester.tap(find.text('Periksa setoran'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simpan setoran'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(BankApp)),
      );
      container.invalidate(readProvider(query('katalog_timbang')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Permintaan belum terkonfirmasi'),
        findsOneWidget,
      );
      expect(store.deposits, hasLength(initialDeposits + 1));
      await tester.ensureVisible(find.text('Coba lagi').first);
      await tester.tap(find.text('Coba lagi').first);
      await tester.pumpAndSettle();
      expect(find.text('Setoran tercatat'), findsOneWidget);
      expect(find.text('2,5 kg'), findsOneWidget);
      expect(store.depositKeys, [
        store.depositKeys.first,
        store.depositKeys.first,
      ]);
      expect(store.deposits, hasLength(initialDeposits + 1));
      await tester.tap(find.text('Akun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Warga'));
      await tester.pumpAndSettle();
      expect(find.text('BS-00032'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('warga melihat jadwal dari layar kecil', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [storeProvider.overrideWithValue(DemoStore())],
        child: const BankApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Situs RW XI Merjosari'), findsOneWidget);
    for (final label in [
      'Pilih peran',
      'Warga',
      'Petugas timbang',
      'Bendahara',
    ]) {
      expect(tester.widget<Text>(find.text(label)).style?.color, ink);
    }
    await tester.tap(find.text('Warga'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, Ani!'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Jadwal terdekat')).style?.color, ink);
    await tester.tap(find.text('Lihat semua'));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal timbang'), findsOneWidget);
    expect(find.text('Depo Vila Bukit Tidar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pengurus bisa membuka stok dan warga bisa membuka riwayat pada 360 px',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(DemoStore())],
          child: const BankApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bendahara'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan operasional'), findsOneWidget);
      await tester.tap(find.byTooltip('Buka navigasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stok material'));
      await tester.pumpAndSettle();
      expect(find.text('Kardus'), findsOneWidget);
      await tester.tap(find.byTooltip('Buka navigasi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Warga'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Riwayat'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Riwayat saya'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _InterruptedDepositStore extends DemoStore {
  final depositKeys = <String>[];

  @override
  Future<List<Data>> read(Query query) async {
    if (query.source == 'katalog_timbang' && depositKeys.isNotEmpty) {
      throw TimeoutException('Katalog belum merespons');
    }
    return super.read(query);
  }

  @override
  Future<dynamic> rpc(String name, [Data args = const {}]) async {
    final result = await super.rpc(name, args);
    if (name == 'catat_setoran') {
      depositKeys.add(args['kunci'] as String);
      if (depositKeys.length == 1) {
        throw TimeoutException('Balasan setoran tidak sampai');
      }
    }
    return result;
  }
}
