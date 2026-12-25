begin;

insert into auth.users(id) values
 ('10000000-0000-0000-0000-000000000001'), ('10000000-0000-0000-0000-000000000002'),
 ('10000000-0000-0000-0000-000000000003'), ('10000000-0000-0000-0000-000000000004');
insert into bank.rt(id, nomor) values ('20000000-0000-0000-0000-000000000001', '10');
insert into bank.anggota(id, nomor, nama, rt_id) values
 ('30000000-0000-0000-0000-000000000001','KL-001','Ani', '20000000-0000-0000-0000-000000000001'),
 ('30000000-0000-0000-0000-000000000002','KL-002','Ani', '20000000-0000-0000-0000-000000000001');
insert into bank.profil(akun_id, peran, anggota_id, nama) values
 ('10000000-0000-0000-0000-000000000001','warga','30000000-0000-0000-0000-000000000001','Ani'),
 ('10000000-0000-0000-0000-000000000002','warga','30000000-0000-0000-0000-000000000002','Ani'),
 ('10000000-0000-0000-0000-000000000003','petugas',null,'Petugas Uji'),
 ('10000000-0000-0000-0000-000000000004','bendahara',null,'Bendahara Uji');
insert into bank.sesi_timbang(id,lokasi,mulai,selesai)
 values ('40000000-0000-0000-0000-000000000001','Depo Uji',now()-interval '1 day',now()+interval '1 day');
insert into bank.petugas_sesi values ('40000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000003');
insert into bank.material(id,nama,satuan,presisi) values
 ('50000000-0000-0000-0000-000000000001','Botol PET','kg',3),
 ('50000000-0000-0000-0000-000000000002','Kardus','kg',3),
 ('50000000-0000-0000-0000-000000000003','Jelantah','liter',2);

set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000004',true);
insert into public.latihan_saya values (auth.uid(),gen_random_uuid(),'{"jadwal":[]}');
select public.simpan_harga('50000000-0000-0000-0000-000000000003',2000,gen_random_uuid());
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',true);
do $$
begin
  assert not exists (select from public.latihan_saya), 'Latihan akun lain bocor';
  assert public.katalog_timbang() @> '[{"nama":"Jelantah","harga_setor":2000}]'::jsonb;
  begin
    perform public.simpan_harga('50000000-0000-0000-0000-000000000003',1,gen_random_uuid());
    raise exception 'Petugas dapat mengubah harga';
  exception when sqlstate 'PT403' then null; end;
  begin
    perform public.catat_setoran(gen_random_uuid(),'40000000-0000-0000-0000-000000000001','kolektif',null,
      '20000000-0000-0000-0000-000000000001','[{"material":"50000000-0000-0000-0000-000000000003","jumlah":"2","harga_setor":1}]');
    raise exception 'Harga kedaluwarsa diterima';
  exception when sqlstate 'PT409' then null; end;
end $$;
do $$
declare
 s constant uuid := '40000000-0000-0000-0000-000000000001';
 r constant uuid := '20000000-0000-0000-0000-000000000001';
 k constant uuid := '61000000-0000-0000-0000-000000000001';
 rows constant jsonb := '[{"material":"50000000-0000-0000-0000-000000000001","jumlah":"12"},{"material":"50000000-0000-0000-0000-000000000002","jumlah":"8"}]';
 result jsonb;
begin
 assert jsonb_array_length(public.cari_anggota('Ani',s)) = 2, 'U-09: nama serupa';
 assert public.konteks_akun()->>'peran' = 'petugas', 'T04: profil petugas';
 assert jsonb_array_length(public.konteks_akun()->'sesi')=1, 'T04: sesi yang ditugaskan';
 result := public.catat_setoran(k,s,'kolektif',null,r,rows);
 assert result = public.catat_setoran(k,s,'kolektif',null,r,rows), 'U-02: ulang harus menghasilkan bukti sama';
 assert result = public.status_permintaan(k), 'U-02: konfirmasi dari draf lokal';
 assert jsonb_array_length(result->'baris') = 2 and (result->>'kolektif')::boolean, 'U-02: dua detail dari RT';
 begin
   perform public.catat_setoran(k,s,'kolektif',null,r,rows-1);
   raise exception 'Kunci lama menerima payload baru';
 exception when sqlstate 'PT409' then null;
 end;
 result := public.catat_setoran(gen_random_uuid(),s,'perorangan','30000000-0000-0000-0000-000000000001',null,
   '[{"material":"50000000-0000-0000-0000-000000000003","jumlah":"2.5"}]');
 assert (result->'baris'->0->>'jumlah')::numeric = 2.5, 'U-08: 2,5 liter';
 perform set_config('bank.bukti_uji',result->>'id',true);
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000004',true);
do $$
begin
  assert (select count(*) from public.latihan_saya)=1;
  perform public.buku(k,date_trunc('month',now())::date,0)
    from unnest(array['setoran','penjualan','jadwal','berita','material','laporan','koreksi']) k;
  perform public.simpan_jadwal(null,now(),'Depo RT 10','','draf',gen_random_uuid());
  assert public.buku('jadwal',null,0) @> '[{"lokasi":"Depo RT 10","status":"draf"}]'::jsonb;
  assert not exists (select from public.jadwal_publik where lokasi='Depo RT 10');
  perform public.simpan_harga('50000000-0000-0000-0000-000000000003',2500,gen_random_uuid());
  assert public.buku('setoran',null,0) @> '[{"baris":[{"material":"Jelantah","harga_setor":2000}]}]'::jsonb, 'Harga bukti berubah';
end $$;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',true);

do $$
declare x text;
begin
 foreach x in array array['0','-4','0.001','NaN','abc','Infinity'] loop
   begin
     perform public.catat_setoran(gen_random_uuid(),'40000000-0000-0000-0000-000000000001','kolektif',null,
       '20000000-0000-0000-0000-000000000001',jsonb_build_array(jsonb_build_object('material','50000000-0000-0000-0000-000000000003','jumlah',x)));
     raise exception 'U-08: jumlah invalid diterima (%).',x;
   exception when sqlstate 'PT400' then null;
   end;
 end loop;
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000001',true);
do $$ begin
 assert public.buka_bukti(current_setting('bank.bukti_uji')::uuid)->>'nomor_bukti' like 'BS-%', 'U-01: anggota A membaca bukti';
 assert (select count(*) from public.riwayat_saya) = 1, 'U-01: riwayat A';
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000002',true);
do $$ begin
 assert (select count(*) from public.riwayat_saya) = 0, 'U-09: riwayat kosong';
 begin
   perform public.buka_bukti(current_setting('bank.bukti_uji')::uuid);
   raise exception 'U-01: anggota B membaca bukti A';
 exception when sqlstate 'PT404' then null;
 end;
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000004',true);
do $$
declare
 sale jsonb;
 payment jsonb;
 preview jsonb;
 b constant uuid := '50000000-0000-0000-0000-000000000001';
begin
 assert (select jumlah from public.stok_internal where material_id=b)=12, 'U-02: stok hanya naik sekali';
 sale := public.catat_penjualan(gen_random_uuid(),'Pengepul Uji','2026-12-09 09:00+07',
   '[{"material":"50000000-0000-0000-0000-000000000001","jumlah":"10","harga_rp":"2000"}]');
 assert (sale->>'nilai_jual')::numeric=20000, 'U-03: nilai jual';
 payment := public.catat_pembayaran(gen_random_uuid(),(sale->>'id')::uuid,'2026-12-09 10:00+07',12000,'UJI-01');
 assert (payment->>'sisa_tagihan')::numeric=8000 and payment->>'status'='sebagian', 'U-03: pembayaran sebagian';
 assert (select jumlah from public.stok_internal where material_id=b)=2, 'U-03: sisa botol';
 assert (select jumlah from public.stok_internal where nama='Kardus')=8, 'U-03: kardus tetap';
 begin
   perform public.catat_pembayaran(gen_random_uuid(),(sale->>'id')::uuid,'2026-12-31 17:30+00',8001,'UJI-02');
   raise exception 'Pembayaran melebihi sisa diterima';
 exception when sqlstate 'PT409' then null;
 end;
 payment := public.catat_pembayaran(gen_random_uuid(),(sale->>'id')::uuid,'2026-12-31 17:30+00',8000,'UJI-02');
 assert payment->>'status'='lunas', 'U-04: pembayaran lunas';
 preview := public.pratinjau_laporan('2026-12-01');
 assert (preview->'agregat'->>'nilai_penjualan')::numeric=20000, 'U-04: nilai penjualan Desember';
 assert (preview->'agregat'->>'penerimaan')::numeric=12000, 'U-04: penerimaan Desember';
 assert (public.pratinjau_laporan('2027-01-01')->'agregat'->>'penerimaan')::numeric=8000, 'U-04: penerimaan Januari WIB';
 perform public.terbitkan_laporan(gen_random_uuid(),'2026-12-01',preview->>'versi',null);
 begin
   perform public.catat_penjualan(gen_random_uuid(),'Pengepul Uji','2026-12-10 09:00+07',
     '[{"material":"50000000-0000-0000-0000-000000000001","jumlah":"3","harga_rp":"2000"}]');
   raise exception 'U-05: stok negatif tersimpan';
 exception when sqlstate 'PT409' then null;
 end;
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',true);
do $$
declare receipt jsonb; result jsonb;
begin
 receipt := public.buka_bukti(current_setting('bank.bukti_uji')::uuid);
 result := public.ajukan_koreksi(gen_random_uuid(),(receipt->>'id')::uuid,'Berat dikoreksi',
   jsonb_build_array(jsonb_build_object('detail_id',receipt->'baris'->0->>'id','jumlah','3')));
 perform set_config('bank.koreksi_uji',result->>'id',true);
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000004',true);
do $$
declare p date; preview jsonb; result jsonb;
begin
 p := date_trunc('month',now() at time zone 'Asia/Jakarta')::date;
 preview := public.pratinjau_laporan(p);
 if not exists(select 1 from public.laporan_publik where periode=p) then
   perform public.terbitkan_laporan(gen_random_uuid(),p,preview->>'versi',null);
 end if;
 result := public.putuskan_koreksi(gen_random_uuid(),current_setting('bank.koreksi_uji')::uuid,true,'Sudah diverifikasi');
 assert (result->'sebelum'->0->>'jumlah')::numeric=2.5, 'U-06: catatan asal tersimpan';
 assert (select jumlah from public.stok_internal where nama='Jelantah')=3, 'U-06: stok direkonsiliasi';
 assert (select revisi from public.laporan_publik where periode=p)=1, 'U-06: snapshot publik lama';
 begin
   perform public.terbitkan_laporan(gen_random_uuid(),p,preview->>'versi','Koreksi timbang');
   raise exception 'U-06: versi lama masih dapat diterbitkan';
 exception when sqlstate 'PT409' then null;
 end;
 preview := public.pratinjau_laporan(p);
 perform public.terbitkan_laporan(gen_random_uuid(),p,preview->>'versi','Koreksi timbang');
 assert (select revisi from public.laporan_publik where periode=p)=2, 'U-06: revisi terbit';
end $$;

set local role anon;
select set_config('request.jwt.claim.sub','',true);
do $$ begin
 assert (select count(*) from public.laporan_publik)>0, 'U-07: laporan bisa dibaca tamu';
 assert not has_table_privilege('anon','bank.anggota','select'), 'U-07: PII anggota privat';
 assert not has_function_privilege('anon','public.buka_bukti(uuid)','execute'), 'U-07: bukti privat';
end $$;

set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000004',true);
do $$
declare
  item jsonb; schedule jsonb; article jsonb;
  start_key uuid := gen_random_uuid();
begin
  item := public.simpan_material(null,'Kertas','kg',2,true,gen_random_uuid());
  assert (public.catat_stok_awal(gen_random_uuid(),now()-interval '2 hours',(item->>'id')::uuid,'0','Hitung fisik')->>'jumlah')::numeric=0,
    'T06: stok awal nol dapat dicatat';
  perform public.simpan_material((item->>'id')::uuid,'Kertas bersih','kg',2,false,gen_random_uuid());
  assert not exists (select 1 from public.material_publik where id=(item->>'id')::uuid),
    'T04: material nonaktif tidak diumumkan';
  schedule := public.simpan_jadwal(null,now(),'Depo Uji','Pengurus','draf',start_key);
  assert schedule=public.simpan_jadwal(null,now(),'Depo Uji','Pengurus','draf',start_key),
    'T08: simpan ulang jadwal tidak menggandakan';
  assert not exists (select 1 from public.jadwal_publik where id=(schedule->>'id')::uuid),
    'T08: jadwal draf tidak diumumkan';
  perform public.simpan_jadwal((schedule->>'id')::uuid,now(),'Depo Uji','Pengurus','terjadwal',gen_random_uuid());
  assert exists (select 1 from public.jadwal_publik where id=(schedule->>'id')::uuid),
    'T08: jadwal diumumkan';
  article := public.simpan_berita(null,'Berita uji','https://rw11merjosari.org/contoh/',current_date,false,gen_random_uuid());
  assert not exists (select 1 from public.berita_publik where id=(article->>'id')::uuid),
    'T08: berita draf tidak diumumkan';
  perform public.simpan_berita((article->>'id')::uuid,'Berita uji','https://rw11merjosari.org/contoh/',current_date,true,gen_random_uuid());
  assert exists (select 1 from public.berita_publik where id=(article->>'id')::uuid),
    'T08: berita diumumkan';
end $$;

rollback;
