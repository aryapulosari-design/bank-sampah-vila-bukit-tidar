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
  await db.exec(await read('penerimaan.sql'));
  console.log('Lulus: akses bukti, idempotensi, penjualan, pembayaran WIB, koreksi, privasi portal, desimal, dan nama serupa.');
} catch (error) {
  console.error([error.message, error.code, error.detail, error.where].filter(Boolean).join('\n'));
  process.exitCode = 1;
} finally {
  await db.close();
}
