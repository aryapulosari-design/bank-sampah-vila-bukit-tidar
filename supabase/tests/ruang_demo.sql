begin;
set local role anon;
do $$
declare
  kode uuid:=gen_random_uuid(); versi uuid:=gen_random_uuid(); baru uuid:=gen_random_uuid();
  data jsonb:='{"jadwal":[],"berita":[],"katalog":[],"setoran":[],"penjualan":[],"koreksi":[],"laporan":[],"awal":{},"permintaan":{}}';
begin
  assert not has_table_privilege('anon','bank.demo_tamu','SELECT');
  assert not has_table_privilege('anon','public.latihan_saya','SELECT');
  assert public.ruang_demo(kode,null,null,null) is null;
  perform public.ruang_demo(kode,null,versi,data);
  assert public.ruang_demo(gen_random_uuid(),null,null,null) is null;
  assert public.ruang_demo(kode,null,null,null)->'isi'=data;
  perform public.ruang_demo(kode,versi,baru,jsonb_set(data,'{setoran}','[{"nomor_bukti":"tes"}]'));
  assert public.ruang_demo(kode,null,null,null)#>>'{isi,setoran,0,nomor_bukti}'='tes';
  begin
    perform public.ruang_demo(kode,versi,gen_random_uuid(),data);
    raise exception 'revisi usang diterima';
  exception when sqlstate 'PT409' then null; end;
  begin
    perform public.ruang_demo(kode,baru,gen_random_uuid(),'{}');
    raise exception 'dokumen tidak sah diterima';
  exception when sqlstate 'PT400' then null; end;
  begin
    perform public.ruang_demo(kode,baru,gen_random_uuid(),data||jsonb_build_object('x',repeat('x',262145)));
    raise exception 'dokumen besar diterima';
  exception when sqlstate 'PT400' then null; end;
  perform public.ruang_demo(kode,baru,gen_random_uuid(),data);
  assert public.ruang_demo(kode,null,null,null)->'isi'=data;
end $$;
rollback;
