import { PGlite } from '@electric-sql/pglite';
import { readFile, readdir } from 'node:fs/promises';
import { randomUUID } from 'node:crypto';

export const akun = ['rw', 'rt01', 'rt02', 'siti', 'rina', 'bendahara'];
const uid = (i) => '22000000-0000-4000-8000-' + String(i + 1).padStart(12, '0');
const fungsi = {
  baca_rw: [],
  ubah_rw: ['aksi', 'data', 'kunci'],
  publik_rw: [],
  kunjung_rw: ['halaman', 'sesi', 'perangkat'],
  catat_penjualan: ['kunci', 'pembeli', 'waktu', 'baris'],
  catat_pembayaran: ['kunci', 'penjualan', 'waktu', 'nominal', 'referensi'],
};
export const dokumen = JSON.parse(await readFile(new URL('./arsip.json', import.meta.url), 'utf8'));
export async function latihan({ folder, lengkap = false } = {}) {
  const db = new PGlite(folder);
  async function rpc(who, name, args = {}) {
    if (!Object.hasOwn(fungsi, name)) throw Error('Layanan tidak tersedia.');
    const i = akun.indexOf(who);
    return db.transaction(async (tx) => {
      await tx.exec(i < 0 ? 'set local role anon' : 'set local role authenticated');
      if (i >= 0) await tx.query("select set_config('request.jwt.claim.sub',$1,true)", [uid(i)]);
      const values = fungsi[name].map((key) =>
        typeof args[key] === 'object' ? JSON.stringify(args[key]) : args[key],
      );
      const result = await tx.query(
        'select public.' + name + '(' + values.map((_, n) => '$' + (n + 1)).join(',') + ') as hasil',
        values,
      );
      return result.rows[0].hasil;
    });
  }
  const baca = (who) => rpc(who, 'baca_rw');
  const ubah = (who, aksi, data, kunci = randomUUID()) => rpc(who, 'ubah_rw', { aksi, data, kunci });
  const siap = { db, rpc, baca, ubah };
  if ((await db.query("select to_regclass('bank.titipan') as tersedia")).rows[0].tersedia) return siap;
  await db.exec(`
    create role anon; create role authenticated; create schema auth;
    create table auth.users (id uuid primary key);
    create function auth.uid() returns uuid language sql stable as
      $$ select nullif(current_setting('request.jwt.claim.sub', true),'')::uuid $$;
    grant usage on schema auth to anon,authenticated;
  `);
  const migrations = new URL('../../../supabase/migrations/', import.meta.url);
  for (const file of (await readdir(migrations)).filter((f) => f.endsWith('.sql')).sort())
    await db.exec(await readFile(new URL(file, migrations), 'utf8'));
  await db.exec(`
    insert into bank.rt(nomor) values('01'),('02');
    insert into bank.anggota(nomor,nama,rt_id) select n,nama,id from bank.rt join
      (values('N-001','Siti','01'),('N-002','Rina','01'),('N-003','Dewi','02'),('N-004','Ani','02')) a(n,nama,rt) on nomor=rt;
    insert into bank.keanggotaan select id,'2026-12-01',rt_id,'Aktif','Latihan' from bank.anggota;
  `);
  for (const [i, key] of akun.entries()) {
    const [peran, nama, nomor] = [
      ['rw', 'Pengurus RW'],
      ['rt', 'Petugas RT 01'],
      ['rt', 'Petugas RT 02'],
      ['warga', 'Siti', 'N-001'],
      ['warga', 'Rina', 'N-002'],
      ['bendahara', 'Bendahara'],
    ][i];
    await db.query('insert into auth.users values ($1)', [uid(i)]);
    await db.query(
      'insert into bank.profil(akun_id,peran,nama,anggota_id) values ($1,$2,$3,(select id from bank.anggota where nomor=$4))',
      [uid(i), peran, nama, nomor],
    );
    if (peran === 'rt')
      await db.query('insert into bank.tugas_rt select $1,id from bank.rt where nomor=$2', [
        uid(i),
        key.slice(2),
      ]);
  }
  for (const [jenis, harga] of [
    ['Botol PET', 3000],
    ['Kardus', 1500],
  ])
    await ubah('rw', 'tarif', { tanggal: '2026-12-01', jenis, harga, umum: true });
  for (const rt of ['01', '02']) {
    await ubah('rw', 'jadwal', {
      tanggal: '2027-02-0' + Number(rt),
      jam: '08:00',
      lokasi: 'Balai RT ' + rt,
      rt,
      penanggung: 'Koordinator RT ' + rt,
      status: 'terjadwal',
    });
    await ubah('rw', 'awal', {
      tanggal: '2026-12-31',
      nasabah: 'N-0' + rt,
      ref: 'AW-' + rt,
      nilai: 20000,
      sumber: 'Buku latihan',
      alasan: 'Saldo pembukaan',
    });
  }
  await ubah('rw', 'kas_awal', {
    tanggal: '2026-12-31',
    ref: 'AW-KAS',
    nilai: 100000,
    sumber: 'Buku latihan',
    alasan: 'Kas pembukaan',
  });
  if (lengkap) await contoh(siap);
  return siap;
}
export const pet = (kg) => ({ jenis: 'Botol PET', kg, harga: 3000 });
export const kardus = (kg) => ({ jenis: 'Kardus', kg, harga: 1500 });
export const setor = (nasabah, baris, tanggal = '2027-01-03') => ({
  nasabah,
  baris,
  tanggal,
  sumber: 'Langsung',
});
export async function contoh({ ubah, baca, rpc }) {
  await ubah('rw', 'arsip', { ...dokumen, setuju: true });
  for (const [rt, data, terima] of [
    [
      '01',
      [setor('N-001', [pet(2), kardus(3)]), setor('N-002', [kardus(4)])],
      { 'Botol PET': 2, Kardus: 7 },
    ],
    ['02', [setor('N-003', [pet(3)]), setor('N-004', [pet(1)])], { 'Botol PET': 4 }],
  ]) {
    const bukti = [];
    for (const d of data) bukti.push((await ubah('rt' + rt, 'setor', d)).kode);
    const { kode } = await ubah('rt' + rt, 'kirim', { tanggal: '2027-01-04', bukti });
    await ubah('rw', 'periksa', { kode, tanggal: '2027-01-04', terima });
  }
  const stok = (await baca('bendahara')).stok;
  const baris = [
    ['Botol PET', 6, 4000],
    ['Kardus', 7, 2000],
  ].map(([jenis, jumlah, harga_rp]) => ({
    material: stok.find((x) => x.jenis === jenis).id,
    jumlah,
    harga_rp,
  }));
  const waktu = '2027-01-07T08:00:00+07:00';
  const jual = await rpc('bendahara', 'catat_penjualan', {
    kunci: randomUUID(),
    pembeli: 'Pengepul latihan',
    waktu,
    baris,
  });
  await rpc('bendahara', 'catat_pembayaran', {
    kunci: randomUUID(),
    penjualan: jual.id,
    waktu,
    nominal: 38000,
    referensi: 'J-001',
  });
  await ubah('bendahara', 'biaya', {
    tanggal: '2027-01-07',
    nilai: 5000,
    alasan: 'Ongkos angkut · Pengemudi',
    sumber: 'Kas tunai',
    ref: 'K-001',
    dibayar: true,
  });
  await ubah('bendahara', 'tarik', {
    tanggal: '2027-01-09',
    nasabah: 'N-001',
    nilai: 10000,
    alasan: 'Siti',
    sumber: 'Tunai',
    ref: 'T-001',
    dibayar: true,
  });
  await ubah('rt01', 'kantong', {
    kode: 'KT-001',
    titik: 'DB-01',
    lokasi: 'Balai RT 01',
    tanggal: '2027-01-10',
    jam: '09:00',
    jenis: 'Kardus',
    kg: 2,
  });
}
