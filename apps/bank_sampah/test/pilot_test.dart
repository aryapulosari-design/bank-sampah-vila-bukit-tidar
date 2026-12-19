import 'dart:async';

import 'package:bank_sampah/app/data.dart';
import 'package:bank_sampah/app/demo.dart';
import 'package:bank_sampah/app/rust_core.dart';
import 'package:bank_sampah/app/theme.dart';
import 'package:bank_sampah/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(initializeRustCore);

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
      container.invalidate(readProvider(query('material_publik')));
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
    if (query.source == 'material_publik' && depositKeys.isNotEmpty) {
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
