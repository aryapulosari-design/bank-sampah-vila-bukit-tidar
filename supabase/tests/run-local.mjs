import { readFile, readdir } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';

const modulePath = process.env.BANK_PGLITE_MODULE;
const { PGlite } = await import(modulePath ? pathToFileURL(modulePath).href : '@electric-sql/pglite');
const db = new PGlite();
const read = (path) => readFile(new URL(path, import.meta.url), 'utf8');

try {
  // Only Supabase's roles and JWT identity are simulated. All application SQL runs in PostgreSQL.
  await db.exec(`
    create role anon;
    create role authenticated;
    create schema auth;
    create table auth.users (id uuid primary key);
    create function auth.uid() returns uuid language sql stable as
      $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
    grant usage on schema auth to anon, authenticated;
  `);
  const migrations = (await readdir(new URL('../migrations/', import.meta.url))).filter((name) => name.endsWith('.sql')).sort();
  for (const name of migrations) await db.exec(await read(`../migrations/${name}`));
  // Proses impor diuji terpisah dari transaksi penerimaan.
  const catalog = await read('../imports/20261027_material_rw11.sql');
  const { baris } = JSON.parse(await read('../../apps/portal/demo/arsip.json'));
  await db.exec("begin; insert into bank.material(nama, satuan, presisi) values ('Kardus', 'kg', 2)");
  await db.exec(catalog);
  await db.exec(catalog);
  const { rows } = await db.query('select nama, satuan, presisi, aktif from bank.material');
  if (rows.length !== 11 || baris.some(({ jenis }) => !rows.some((r) =>
    r.nama === jenis && r.satuan === 'kg' &&
    (jenis === 'Kardus' ? r.aktif && r.presisi === 2 : !r.aktif && r.presisi === 3)
  ))) throw Error('Katalog berbeda dari rekap atau data lama berubah');
  if ((await db.query('select 1 from bank.setoran limit 1')).rows.length)
    throw Error('Impor nama material membuat setoran');
  await db.exec('rollback');
  console.log('Lulus: dua kali impor, 11 jenis unik, Kardus tetap aktif, tanpa setoran.');
  await db.exec(await read('penerimaan.sql'));
  await db.exec(await read('ruang_demo.sql'));
  console.log('Lulus: ruang tamu terpisah, kode bersama, revisi, ukuran, dan atur ulang.');
  console.log('Lulus: akses bukti, idempotensi, penjualan, pembayaran WIB, koreksi, privasi portal, desimal, dan nama serupa.');
} catch (error) {
  console.error([error.message, error.code, error.detail, error.where].filter(Boolean).join('\n'));
  process.exitCode = 1;
} finally {
  await db.close();
}
