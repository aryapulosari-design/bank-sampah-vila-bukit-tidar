create schema bank;
revoke all on schema bank from public;

create table bank.rt (
  id uuid primary key default gen_random_uuid(),
  nomor text not null unique check (btrim(nomor) <> '')
);
create table bank.anggota (
  id uuid primary key default gen_random_uuid(),
  nomor text not null unique,
  nama text not null check (btrim(nama) <> ''),
  rt_id uuid not null references bank.rt,
  aktif boolean not null default true
);
create table bank.profil (
  akun_id uuid primary key references auth.users on delete cascade,
  peran text not null check (peran in ('warga','petugas','bendahara')),
  anggota_id uuid unique references bank.anggota,
  nama text not null check (btrim(nama) <> ''),
  aktif boolean not null default true,
  check ((peran='warga') = (anggota_id is not null))
);
create table bank.sesi_timbang (
  id uuid primary key default gen_random_uuid(),
  lokasi text not null,
  mulai timestamptz not null,
  selesai timestamptz,
  check (selesai is null or selesai > mulai)
);
create table bank.petugas_sesi (
  sesi_id uuid not null references bank.sesi_timbang,
  akun_id uuid not null references bank.profil,
  primary key (sesi_id, akun_id)
);
create table bank.material (
  id uuid primary key default gen_random_uuid(),
  nama text not null unique,
  satuan text not null check (btrim(satuan) <> ''),
  presisi smallint not null check (presisi between 0 and 3),
  aktif boolean not null default true,
  unique (id,satuan)
);
create sequence bank.nomor_bukti;
create table bank.setoran (
  id uuid primary key default gen_random_uuid(),
  nomor_bukti text not null unique,
  sesi_id uuid not null references bank.sesi_timbang,
  anggota_id uuid references bank.anggota,
  rt_asal_id uuid not null references bank.rt,
  kolektif boolean not null,
  petugas_id uuid not null references bank.profil,
  waktu timestamptz not null default now(),
  check ((kolektif and anggota_id is null) or (not kolektif and anggota_id is not null))
);
create table bank.detail_setoran (
  id uuid primary key default gen_random_uuid(),
  setoran_id uuid not null references bank.setoran,
  material_id uuid not null,
  jumlah numeric(14,3) not null check (jumlah > 0 and jumlah <> 'NaN'),
  satuan text not null,
  foreign key (material_id,satuan) references bank.material(id,satuan),
  unique (setoran_id,material_id)
);
create table bank.penjualan (
  id uuid primary key default gen_random_uuid(),
  pembeli text not null check (btrim(pembeli) <> ''),
  diserahkan timestamptz not null,
  pembuat_id uuid not null references bank.profil
);
create table bank.detail_jual (
  id uuid primary key default gen_random_uuid(),
  penjualan_id uuid not null references bank.penjualan,
  material_id uuid not null,
  jumlah numeric(14,3) not null check (jumlah > 0 and jumlah <> 'NaN'),
  satuan text not null,
  harga_rp numeric(16,0) not null check (harga_rp > 0 and harga_rp <> 'NaN'),
  nilai_rp numeric(16,0) generated always as (round(jumlah*harga_rp)) stored check (nilai_rp > 0),
  foreign key (material_id,satuan) references bank.material(id,satuan),
  unique (penjualan_id,material_id)
);
create table bank.pembayaran (
  id uuid primary key default gen_random_uuid(),
  penjualan_id uuid not null references bank.penjualan,
  diterima timestamptz not null,
  nominal_rp numeric(16,0) not null check (nominal_rp > 0 and nominal_rp <> 'NaN'),
  referensi text not null check (btrim(referensi) <> ''),
  pembuat_id uuid not null references bank.profil
);
create table bank.koreksi (
  id uuid primary key default gen_random_uuid(),
  target_id uuid not null references bank.setoran,
  sebelum jsonb not null,
  usulan jsonb not null,
  alasan text not null check (btrim(alasan) <> ''),
  pengusul_id uuid not null references bank.profil,
  waktu timestamptz not null default now(),
  status text not null default 'menunggu' check (status in ('menunggu','disetujui','ditolak')),
  pemeriksa_id uuid references bank.profil,
  diperiksa timestamptz,
  alasan_keputusan text
);
create unique index koreksi_menunggu_target on bank.koreksi(target_id) where status='menunggu';
create table bank.mutasi_stok (
  id uuid primary key default gen_random_uuid(),
  material_id uuid not null,
  satuan text not null,
  delta numeric(14,3) not null check ((delta <> 0 or jenis='awal') and delta <> 'NaN'),
  waktu timestamptz not null,
  jenis text not null check (jenis in ('awal','setoran','penjualan','koreksi')),
  sumber_id uuid not null,
  pencatat_id uuid not null references bank.profil,
  alasan text,
  foreign key (material_id,satuan) references bank.material(id,satuan),
  unique (jenis,sumber_id,material_id)
);
create unique index satu_stok_awal on bank.mutasi_stok(material_id) where jenis='awal';
create table bank.permintaan (
  akun_id uuid not null references bank.profil,
  kunci uuid not null,
  operasi text not null,
  payload jsonb not null,
  hasil jsonb not null,
  primary key (akun_id,kunci)
);
create table bank.laporan_terbit (
  id uuid primary key default gen_random_uuid(),
  periode date not null check (extract(day from periode)=1),
  revisi integer not null check (revisi > 0),
  agregat jsonb not null,
  alasan_revisi text,
  penerbit_id uuid not null references bank.profil,
  terbit timestamptz not null default now(),
  unique (periode,revisi)
);
create table bank.jadwal (
  id uuid primary key default gen_random_uuid(),
  mulai timestamptz not null,
  lokasi text not null check (btrim(lokasi) <> ''),
  kontak_resmi text not null default '',
  status text not null check (status in ('draf','terjadwal','ditunda','selesai'))
);
create table bank.berita (
  id uuid primary key default gen_random_uuid(),
  judul text not null check (btrim(judul) <> ''),
  url text not null check (url ~ '^https://[^[:space:]]+$'),
  tanggal date not null,
  terbit boolean not null default false
);

create index anggota_rt_nama on bank.anggota(rt_id,nama);
create index setoran_anggota_waktu on bank.setoran(anggota_id,waktu desc);
create index setoran_sesi_waktu on bank.setoran(sesi_id,waktu desc);
create index setoran_waktu on bank.setoran(waktu);
create index mutasi_material_waktu on bank.mutasi_stok(material_id,waktu);
create index pembayaran_penjualan_diterima on bank.pembayaran(penjualan_id,diterima);
create index pembayaran_periode on bank.pembayaran(diterima);
create index penjualan_diserahkan on bank.penjualan(diserahkan);

do $$
declare t record;
begin
  for t in select tablename from pg_tables where schemaname='bank' loop
    execute format('alter table bank.%I enable row level security',t.tablename);
  end loop;
end $$;

grant usage on schema bank to anon, authenticated;
grant select (id,mulai,lokasi,kontak_resmi,status) on bank.jadwal to anon, authenticated;
grant select (id,nama,satuan,presisi,aktif) on bank.material to anon, authenticated;
grant select (id,judul,url,tanggal,terbit) on bank.berita to anon, authenticated;
grant select (periode,revisi,agregat,alasan_revisi,terbit) on bank.laporan_terbit to anon, authenticated;
create policy baca_jadwal on bank.jadwal for select to anon,authenticated using (status <> 'draf');
create policy baca_material on bank.material for select to anon,authenticated using (aktif);
create policy baca_berita on bank.berita for select to anon,authenticated using (terbit);
create policy baca_laporan on bank.laporan_terbit for select to anon,authenticated using (true);

create view public.jadwal_publik with (security_invoker=true) as
  select id,mulai,lokasi,kontak_resmi,status from bank.jadwal where status <> 'draf';
create view public.material_publik with (security_invoker=true) as
  select id,nama,satuan,presisi from bank.material where aktif;
create view public.berita_publik with (security_invoker=true) as
  select id,judul,url,tanggal from bank.berita where terbit;
create view public.laporan_publik with (security_invoker=true) as
  select distinct on (periode) periode,revisi,agregat,alasan_revisi,terbit
  from bank.laporan_terbit order by periode,revisi desc;

revoke all on public.jadwal_publik,public.material_publik,public.berita_publik,public.laporan_publik from public,anon,authenticated;
grant select on public.jadwal_publik,public.material_publik,public.berita_publik,public.laporan_publik to anon,authenticated;
