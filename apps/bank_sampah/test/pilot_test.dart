import 'package:bank_sampah/app/data.dart';
import 'package:bank_sampah/app/demo.dart';
import 'package:bank_sampah/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('jumlah menerima koma WIB dan menolak presisi yang berlebih', () {
    expect(normalizeQuantity('2,5', 2), '2.5');
    expect(normalizeQuantity('0', 3), isNull);
    expect(normalizeQuantity('-2', 3), isNull);
    expect(normalizeQuantity('0,001', 2), isNull);
  });

  testWidgets(
    'petugas memilih Ani yang tepat, lalu warga menerima bukti 2,5 kg',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 950);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeProvider.overrideWithValue(DemoStore())],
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
      expect(find.text('Setoran tercatat'), findsOneWidget);
      expect(find.text('2,5 kg'), findsOneWidget);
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
