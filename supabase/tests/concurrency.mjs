
import assert from 'node:assert/strict';
import { readFile, readdir } from 'node:fs/promises';
import { setTimeout } from 'node:timers/promises';
import { pathToFileURL } from 'node:url';

const endpoint = new URL(process.env.BANK_TEST_DATABASE_URL ?? 'postgresql://postgres@127.0.0.1:55497/bank_pilot_test');
if (!['127.0.0.1', 'localhost'].includes(endpoint.hostname) || !/^\/bank_pilot_test(?:_\w+)?$/.test(endpoint.pathname)) {
  throw new Error('Gunakan database PostgreSQL lokal kosong bank_pilot_test.');
}
const imported = await import(process.env.BANK_PG_MODULE ? pathToFileURL(process.env.BANK_PG_MODULE).href : 'pg');
const { Client } = imported.default ?? imported;
const clients = Array.from({ length: 3 }, () => new Client({ connectionString: endpoint.toString() }));
const [admin, first, second] = clients;
const text = (path) => readFile(new URL(path, import.meta.url), 'utf8');

try {
  for (const client of clients) await client.connect();
  const schemas = await admin.query("select schema_name from information_schema.schemata where schema_name in ('bank','auth')");
  assert.equal(schemas.rowCount, 0, 'Jalankan pada database uji kosong.');
  await admin.query(
    "do $$ begin if not exists(select 1 from pg_roles where rolname='anon') then create role anon; end if;" +
    "if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated; end if; end $$;" +
    "create schema auth; create table auth.users(id uuid primary key);" +
    "create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;" +
    "grant usage on schema auth to authenticated;",
  );
  const migrations = (await readdir(new URL('../migrations/', import.meta.url))).filter((name) => name.endsWith('.sql')).sort();
  for (const name of migrations) await admin.query(await text('../migrations/' + name));
  await admin.query(await text('penerimaan.sql'));
  const profile = '10000000-0000-0000-0000-000000000004';
  const material = '50000000-0000-0000-0000-000000000001';
  await admin.query(
    "insert into auth.users values ('" + profile + "');" +
    "insert into bank.profil(akun_id,peran,nama) values ('" + profile + "','bendahara','Penguji');" +
    "insert into bank.material(id,nama,satuan,presisi) values ('" + material + "','Botol PET','kg',3);",
  );

  async function useRole(client) {
    await client.query('begin');
    await client.query('set local role authenticated');
    await client.query("select set_config('request.jwt.claim.sub',$1,true)", [profile]);
  }

  await useRole(first);
  await first.query("select public.catat_stok_awal(gen_random_uuid(),now()-interval '1 hour',$1,'2','Hitung fisik')", [material]);
  await first.query('commit');

  const sell = (client) => client.query(
    "select public.catat_penjualan(gen_random_uuid(),'Uji paralel',now(),$1::jsonb)",
    [JSON.stringify([{ material, jumlah: '2', harga_rp: '2000' }])],
  );
  await useRole(first);
  await useRole(second);
  await sell(first);
  const losing = sell(second).then(() => 'unexpected_success', (error) => error.code);
  const pid = (await admin.query("select pid from pg_stat_activity where pid=$1", [second.processID])).rows[0].pid;
  let blocked = false;
  for (let i = 0; i < 120 && !blocked; i++) {
    const { rows } = await admin.query("select wait_event_type, wait_event from pg_stat_activity where pid=$1", [pid]);
    blocked = rows[0]?.wait_event_type === 'Lock' && rows[0]?.wait_event === 'advisory';
    if (!blocked) await setTimeout(15);
  }
  assert.ok(blocked, 'Transaksi kedua harus menunggu penguncian sebelum memeriksa stok.');
  await first.query('commit');
  assert.equal(await losing, 'PT409', 'Transaksi kedua harus ditolak setelah melihat stok terbaru.');
  await second.query('rollback');
  const count = await admin.query('select count(*)::int from bank.penjualan');
  const balance = await admin.query('select bank.saldo($1)::int as qty', [material]);
  assert.equal(count.rows[0].count, 1);
  assert.equal(balance.rows[0].qty, 0);
  console.log('Lulus: U-05, hanya satu penjualan paralel disahkan dan saldo akhir tepat nol.');
} finally {
  await Promise.allSettled(clients.map((client) => client.end()));
}
