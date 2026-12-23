import { test } from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { latihan, dokumen, pet, kardus, setor } from './db.mjs';
import { report, checkArchive, gram, sum, byType } from '../layanan/laporan.mjs';
import { sheets } from '../layanan/excel.mjs';

const jan = { month: '2027-01' },
  feb = { month: '2027-02' };
const money = (d) => sum(d.jurnal, 'tabungan');
const cash = (d) => sum(d.jurnal, 'kas');
test('Bukti RW XI, pembatasan akun, siklus, penutupan dan pemindahan RT', async (t) => {
  const { db, baca, ubah, rpc } = await latihan();
  t.after(() => db.close());
  await t.test(
    '11 baris, dua lembar satu tanggal, persetujuan, duplikat, selisih dan isolasi',
    async () => {
      const before = await baca('rw'),
        d = { ...dokumen, setuju: true };
      await assert.rejects(ubah('rw', 'arsip', dokumen), /setujui/);
      await assert.rejects(ubah('rt01', 'arsip', d), /Akses/);
      await ubah('rw', 'arsip', d);
      await assert.rejects(ubah('rw', 'arsip', d), /sudah ada/);
      const copy = structuredClone(d);
      copy.kode += '-B';
      copy.sumber += 'B';
      copy.baris[1].tertulis += 100;
      await ubah('rw', 'arsip', copy);
      const after = await baca('rw'),
        [doc, other] = after.arsip;
      assert.equal(after.arsip.length, 2);
      const a = checkArchive(doc);
      assert.deepEqual([a.gram, a.nilai, a.selisih, a.cocok], [675000, 1637400, 0, true]);
      assert.deepEqual(
        a.rows.map((b) => b.nilai),
        [76500, 393000, 242000, 726000, 25000, 93750, 42000, 20000, 13750, 1200, 4200],
      );
      assert.ok(a.rows[3].ragu);
      assert.equal(checkArchive(other).rows[1].selisih, 100);
      assert.ok(!checkArchive(other).cocok);
      await ubah('rw', 'nama_arsip', {
        kode: d.kode,
        posisi: 4,
        baku: 'Botol uji',
        alasan: 'Hanya pengujian',
      });
      const baru = (await baca('rw')).arsip[0];
      assert.deepEqual(
        [baru.baris[3].jenis, baru.baris[3].baku, checkArchive(baru).nilai],
        ['Botol / Bodong', 'Botol uji', 1637400],
      );
      assert.equal(
        (await db.query("select baris->3->>'ragu' asli from bank.arsip where kode=$1", [d.kode])).rows[0]
          .asli,
        'true',
      );
      for (const k of ['anggota', 'tarif', 'stok', 'bukti', 'jurnal', 'jual'])
        assert.deepEqual(after[k], before[k]);
      assert.equal(gram('76,5'), gram('76.5'));
      for (const v of ['0', '-3', '1,2.4', '1.2345', '', '2 500']) assert.equal(gram(v), null);
    },
  );
  await t.test('Akses, 9 → 8,8 kg, timbang ulang, permintaan ganda dan perhitungan saldo', async () => {
    const key = randomUUID(),
      data = setor('N-001', [pet(2), kardus(3)]);
    await assert.rejects(ubah('rt02', 'setor', data), /RT ini/);
    await assert.rejects(ubah('rt01', 'setor', setor('N-001', [kardus('1,2.3')])));
    await assert.rejects(ubah('rt01', 'setor', setor('N-001', [{ ...pet(2), harga: 50000 }])), /tarif/);
    const a = await ubah('rt01', 'setor', data, key);
    assert.deepEqual(a, await ubah('rt01', 'setor', data, key));
    const b = await ubah('rt01', 'setor', setor('N-002', [kardus(4)]));
    const personal = await baca('siti');
    assert.equal(personal.bukti.length, 1);
    assert.equal(personal.anggota.length, 1);
    assert.equal(money(personal), 20000);
    assert.equal(sum(personal.bukti[0].baris, 'nilai'), 10500);
    assert.equal((await baca('rt02')).bukti, undefined);
    assert.equal((await baca('rt01')).jurnal, undefined);
    assert.equal(personal.arsip, undefined);
    assert.equal(personal.log, undefined);
    await assert.rejects(baca('anon'));
    await assert.rejects(ubah('rina', 'aduan', { kode: a.kode, alasan: 'Uji' }), /tidak tersedia/);
    const kirim = { tanggal: '2027-01-04', bukti: [a.kode, b.kode] };
    const { kode } = await ubah('rt01', 'kirim', kirim);
    await assert.rejects(ubah('rt01', 'kirim', kirim), /belum dikirim/);
    const uji = {
      kode,
      tanggal: '2027-01-04',
      terima: { 'Botol PET': 2, Kardus: '6,8' },
      alasan: 'Periksa timbangan',
    };
    await ubah('rw', 'periksa', uji);
    assert.equal(money(await baca('siti')), 20000);
    assert.equal(report(await baca('rw'), jan).kiriman.find((r) => r[3] === 'Kardus')[6], -0.2);
    uji.terima.Kardus = 7;
    uji.alasan = 'Timbang ulang sesuai';
    const id = randomUUID();
    await ubah('rw', 'periksa', uji, id);
    await ubah('rw', 'periksa', uji, id);
    await assert.rejects(ubah('rw', 'periksa', uji), /selesai/);
    assert.equal(money(await baca('siti')), 30500);
    const rows = sheets(await baca('rt01'), jan, 'rekap', null);
    assert.ok(!rows.find((r) => r[0] === 'Buku Kas' || r[0] === 'Mutasi Tabungan'));
    assert.equal(rows[2][2].length, 3);
    assert.deepEqual(report(await baca('rw'), jan).wilayah, [['01', 2, 2, 9, 16500, 0]]);
  });
  await t.test('Penjualan, pembayaran sebagian, penarikan serentak dan kas', async () => {
    const awal = await baca('bendahara');
    const waktu = '2027-01-07T10:00:00+07:00';
    const baris = [{ material: awal.stok.find((s) => s.jenis === 'Kardus').id, jumlah: 3, harga_rp: 2000 }];
    const jual = await rpc('bendahara', 'catat_penjualan', {
      pembeli: 'Pengepul',
      baris,
      waktu,
      kunci: randomUUID(),
    });
    assert.equal(cash(await baca('bendahara')), 100000);
    const pay = { penjualan: jual.id, waktu, nominal: 2500, referensi: 'J-001', kunci: randomUUID() };
    await rpc('bendahara', 'catat_pembayaran', pay);
    await rpc('bendahara', 'catat_pembayaran', pay);
    await assert.rejects(
      rpc('bendahara', 'catat_pembayaran', { ...pay, kunci: randomUUID() }),
      /sudah tercatat/,
    );
    assert.equal(cash(await baca('bendahara')), 102500);
    const tr = {
      tanggal: '2027-01-09',
      ref: 'T-001',
      nasabah: 'N-001',
      nilai: 10000,
      sumber: 'Tunai',
      alasan: 'Siti',
      dibayar: true,
    };
    await assert.rejects(ubah('bendahara', 'tarik', { ...tr, nilai: 50000 }), /Saldo/);
    await assert.rejects(ubah('bendahara', 'tarik', { ...tr, dibayar: false }), /berhasil/);
    const k = randomUUID();
    await ubah('bendahara', 'tarik', tr, k);
    await ubah('bendahara', 'tarik', tr, k);
    assert.equal(money(await baca('siti')), 20500);
    assert.equal(cash(await baca('rw')), 92500);
    const requests = await Promise.allSettled(
      ['T-002', 'T-003'].map((ref) =>
        ubah('bendahara', 'tarik', { ...tr, ref, nilai: 15000, nasabah: 'N-002' }),
      ),
    );
    assert.equal(requests.filter((r) => r.status === 'fulfilled').length, 1);
  });
  await t.test('Perubahan tarif dan harga terkunci', async () => {
    for (const [tanggal, harga, kg] of [
      ['2027-01-11', 2000, 2],
      ['2027-01-12', 1800, 3],
    ]) {
      await ubah('rw', 'tarif', { tanggal, harga, jenis: 'Kardus' });
      await ubah('rt01', 'setor', setor('N-002', [{ ...kardus(kg), harga }], tanggal));
    }
    const a = byType((await baca('rina')).bukti.filter((t) => !t.sah));
    assert.deepEqual([a.length, sum(a, 'gram'), sum(a, 'nilai')], [2, 5000, 9400]);
  });
  await t.test('Batas bulan dan kantong anonim tanpa hitung ganda', async () => {
    await ubah('rt01', 'kantong', {
      tanggal: '2027-01-30',
      jam: '09:00',
      kode: 'DB1',
      lokasi: 'Balai',
      titik: '01',
      jenis: 'Kardus',
      kg: '2.0',
    });
    const awal = report(await baca('rw'), jan);
    assert.equal(awal.tanpaNama, 2000);
    assert.equal(money(await baca('siti')), 20500);
    const data = { ...setor('N-001', [{ ...kardus(2), harga: 1800 }], '2027-01-31'), kantong: 'DB1' };
    const a = await ubah('rt01', 'setor', data);
    await assert.rejects(ubah('rt01', 'setor', data));
    const { kode } = await ubah('rt01', 'kirim', { tanggal: '2027-01-31', bukti: [a.kode] });
    await ubah('rw', 'anggota', {
      nasabah: 'N-001',
      tanggal: '2027-02-01',
      status: 'Aktif',
      rt: '02',
      alasan: 'Pindah',
    });
    await assert.rejects(ubah('rt01', 'setor', setor('N-001', [pet(1)], '2027-02-02')));
    await ubah('rw', 'periksa', { kode, tanggal: '2027-02-01', terima: { Kardus: 2 } });
    const db = await baca('rw'),
      j = report(db, jan),
      f = report(db, feb);
    assert.ok(j.pending.some((t) => t.kode === a.kode));
    assert.equal(f.sah[0].rt, '01');
    assert.equal(f.tabungan.awal, j.tabungan.akhir);
    assert.equal(f.stock, j.stock + 2000);
    assert.equal(f.fisik, 0);
    assert.equal(money(await baca('siti')), 24100);
    await ubah('rt02', 'setor', setor('N-001', [pet(1)], '2027-02-02'));
    await ubah('rw', 'tutup', { tanggal: '2027-01-01' });
    await assert.rejects(ubah('rt01', 'setor', setor('N-002', [pet(1)])), /sudah ditutup/);
  });
});
test('Draf, retur satu bukti, pembatalan, penyesuaian dan laporan warga', async (t) => {
  const { db, baca, ubah, rpc } = await latihan();
  t.after(() => db.close());
  const tanggal = '2027-01-04';
  const a = await ubah('rt01', 'setor', { ...setor('N-001', [pet(2)]), status: 'Draf' });
  assert.ok(!(await baca('siti')).bukti);
  await ubah('rt01', 'ajukan', { kode: a.kode, tanggal });
  const b = await ubah('rt01', 'setor', setor('N-002', [kardus(4)]));
  const packet = await ubah('rt01', 'kirim', { tanggal, bukti: [a.kode, b.kode] });
  await ubah('rw', 'kembali', { kode: packet.kode, tanggal, bukti: b.kode, alasan: 'Periksa kardus' });
  assert.equal((await baca('rina')).bukti[0].status, 'Perlu Koreksi');
  assert.equal((await baca('siti')).bukti[0].status, 'Menunggu Verifikasi');
  await ubah('rt01', 'perbaiki', { kode: b.kode, tanggal, baris: [kardus(3)], alasan: 'Ukur kembali' });
  const { kode } = await ubah('rt01', 'kirim', { tanggal, bukti: [a.kode, b.kode] });
  await ubah('rw', 'periksa', { tanggal, kode, terima: { 'Botol PET': 2, Kardus: 3 } });
  await ubah('siti', 'aduan', { kode: a.kode, alasan: 'Periksa nilai' });
  await ubah('rw', 'koreksi', {
    bukti: a.kode,
    tanggal,
    nilai: 500,
    arah: 'Kurang',
    sumber: 'Koreksi resmi',
    ref: 'KR-01',
    alasan: 'Persetujuan latihan',
  });
  await ubah('rw', 'jawab', { id: 1, alasan: 'Sudah dikoreksi' });
  const result = await baca('siti');
  assert.equal(money(result), 25500);
  assert.equal(result.aduan[0].keputusan, 'Sudah dikoreksi');
  assert.equal(result.bukti[0].baris[0].nilai, 6000);
  const cancel = await ubah('rt01', 'setor', setor('N-002', [pet(1)]));
  await ubah('rt01', 'batal', { kode: cancel.kode, tanggal, alasan: 'Tidak jadi setor' });
  assert.equal(report(await baca('rw'), jan).pending.length, 0);
  await assert.rejects(
    ubah('rw', 'anggota', {
      nasabah: 'N-001',
      tanggal: '2027-02-01',
      rt: '01',
      status: 'Ditutup',
      alasan: 'Uji',
    }),
    /saldo/,
  );
  const pub = await rpc('anon', 'publik_rw');
  assert.doesNotMatch(JSON.stringify(pub), /N-00|Siti|KRM-|S-00/);
  await rpc('anon', 'kunjung_rw', { halaman: 'Jadwal', sesi: randomUUID(), perangkat: randomUUID() });
  assert.equal((await baca('rw')).statistik[0].jumlah, 1);
});
test('Rekonsiliasi Januari 2027 dari buku lengkap', async (t) => {
  const { db, baca } = await latihan({ lengkap: true });
  t.after(() => db.close());
  const r = report(await baca('rw'), jan);
  assert.deepEqual(
    [
      r.orang,
      r.sah.length,
      r.kg,
      r.nilai,
      r.tabungan.awal,
      r.tabungan.akhir,
      r.kas.akhir,
      r.stock,
      r.tanpaNama,
    ],
    [4, 4, 13, 28500, 40000, 58500, 123000, 0, 2000],
  );
});
