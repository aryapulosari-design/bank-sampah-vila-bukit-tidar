import 'dart:convert';

import 'package:bank_sampah/app/data.dart';
import 'package:bank_sampah/app/updates.dart';
import 'package:bank_sampah/shared/panduan_peran.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final info = <String, dynamic>{
    'version': '1.0.7',
    'code': 8,
    'package': 'org.rw11merjosari.bank_sampah',
    'sha256': 'A' * 64,
  };
  final newer = AndroidRelease.parse(jsonEncode(info));
  test('Tawarkan hanya kode versi yang lebih baru', () {
    expect(newer.newerThan(7), isTrue);
    expect(newer.newerThan(8), isFalse);
    expect(newer.newerThan(9), isFalse);
    expect(newer.sha256, 'a' * 64);
  });

  test('Tolak paket lain, kode salah, jalur bebas dan checksum rusak', () {
    for (final change in [
      {'package': 'lain'},
      {'code': -1},
      {'code': '8'},
      {'version': '../a'},
      {'sha256': 'a' * 63},
      {'sha256': '!' * 64},
      {'version': null},
    ]) {
      expect(
        () => AndroidRelease.parse(jsonEncode({...info, ...change})),
        throwsFormatException,
      );
    }
  });

  testWidgets('Panduan menjelaskan alur tiga peran di layar kecil', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: PanduanPeran())),
      ),
    );
    await tester.tap(find.text('Panduan peran'));
    await tester.pumpAndSettle();
    expect(find.textContaining('pemilik setoran'), findsOneWidget);
    expect(find.textContaining('ajukan koreksi'), findsOneWidget);
    expect(find.textContaining('pembayaran di Penjualan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  if (appEnvironment != 'production') return;
  const channel = MethodChannel('rw11/updates');
  int checks = 0;
  final calls = <MethodCall>[];
  bool deny = false;
  Future<void> start(
    WidgetTester tester,
    Future<AndroidRelease> Function() read,
  ) async {
    checks = 0;
    calls.clear();
    deny = false;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'installed') return {'version': '1.0.6', 'code': 7};
      calls.add(call);
      if (deny) throw PlatformException(code: 'permission');
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      MaterialApp(
        home: UpdateGate(
          readRelease: () {
            checks++;
            return read();
          },
          child: const Scaffold(body: UpdateButton()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Otomatis saat dibuka, tunda, cek manual, baru unduh atas permintaan',
    (tester) async {
      await start(tester, () async => newer);
      expect(find.text('Pembaruan tersedia'), findsOneWidget);
      expect(calls, isEmpty);
      await tester.tap(find.text('Nanti'));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(checks, 1);
      await tester.tap(find.text('Cek pembaruan'));
      await tester.pumpAndSettle();
      expect(checks, 2);
      await tester.tap(find.text('Perbarui'));
      await tester.pumpAndSettle();
      expect(calls.single.method, 'update');
      expect(calls.single.arguments, {
        'code': 8,
        'version': '1.0.7',
        'sha256': 'a' * 64,
      });
      expect(find.text('Pembaruan tersedia'), findsNothing);
    },
  );

  testWidgets('Saat koneksi putus aplikasi tetap bisa digunakan', (
    tester,
  ) async {
    await start(tester, () async => throw const FormatException());
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.text('Cek pembaruan'));
    await tester.pumpAndSettle();
    expect(find.text('Versi belum bisa diperiksa'), findsOneWidget);
    expect(calls, isEmpty);
  });

  testWidgets('Tidak ada penawaran pada versi sama', (tester) async {
    await start(tester, () async => AndroidRelease('1.0.6', 7, 'b' * 64));
    expect(find.byType(AlertDialog), findsNothing);
    expect(checks, 1);
    expect(calls, isEmpty);
  });

  testWidgets('Jika izin ditolak tetap bisa kembali', (tester) async {
    await start(tester, () async => newer);
    deny = true;
    await tester.tap(find.text('Perbarui'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Izin pemasangan'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
}
