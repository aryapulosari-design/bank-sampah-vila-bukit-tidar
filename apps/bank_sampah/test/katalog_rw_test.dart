import 'dart:convert';
import 'dart:io';

import 'package:bank_sampah/app/data.dart';
import 'package:bank_sampah/app/demo.dart';
import 'package:bank_sampah/app/rust_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(initializeRustCore);
  test(
    '11 jenis lembar RW 11 tersedia dan tidak menggandakan Kardus',
    () async {
      final sheet = jsonDecode(
        File('../portal/demo/arsip.json').readAsStringSync(),
      );
      final lines = rows(sheet['baris']);
      expect(sheet['tanggal'], '2026-10-27');
      expect(lines.length, 11);
      final store = DemoStore();
      await store.signIn('petugas', '');
      final items = await store.read(query('material_publik'));
      var grams = 0, total = 0;
      for (final line in lines) {
        final g = (double.parse(line['kg']) * 1000).round();
        grams += g;
        final amount = (g * (line['harga'] as int)) ~/ 1000;
        expect(amount, line['tertulis']);
        total += amount;
        final match = items.where((i) => i['nama'] == line['jenis']);
        expect(match.length, 1, reason: line['jenis']);
        expect(match.single['satuan'], 'kg');
      }
      expect(grams, 675000);
      expect(total, 1637400);
      expect(total, sheet['tertulis']);
      expect(items.map((e) => e['id']).toSet().length, items.length);
      expect(items.length, 15);
      expect(
        items.singleWhere((i) => i['id'] == 'jelantah')['satuan'],
        'liter',
      );
    },
  );
}
