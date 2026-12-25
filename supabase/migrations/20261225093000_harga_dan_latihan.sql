-- Harga acuan saat penimbangan. Tidak mengubah kas atau saldo nasabah.
alter table bank.material add column harga_setor integer check (harga_setor between 1 and 10000000);
alter table bank.detail_setoran add column harga_setor integer check (harga_setor between 1 and 10000000);

create function bank.katalog_timbang() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
  perform bank.izin('petugas','bendahara');
  return (select coalesce(jsonb_agg(to_jsonb(m) order by m.nama),'[]'::jsonb) from bank.material m where m.aktif);
end $$;

create function bank.simpan_harga(material uuid, harga integer, kunci uuid) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare payload jsonb := jsonb_build_array(material,harga); result jsonb;
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'simpan_harga',payload);
  if result is not null then return result; end if;
  if harga is null or harga not between 1 and 10000000 then
    raise sqlstate 'PT400' using message='Isi harga Rp1 sampai Rp10.000.000 per satuan.';
  end if;
  update bank.material as m set harga_setor=harga where m.id=material and m.aktif returning to_jsonb(m) into result;
  if not found then raise sqlstate 'PT409' using message='Aktifkan material di katalog terlebih dahulu.'; end if;
  return bank.akhiri_permintaan(kunci,'simpan_harga',payload,result);
end $$;

create function public.katalog_timbang() returns jsonb language sql stable security invoker set search_path=''
as $$select bank.katalog_timbang()$$;
create function public.simpan_harga(material uuid,harga integer,kunci uuid) returns jsonb language sql volatile security invoker set search_path=''
as $$select bank.simpan_harga(material,harga,kunci)$$;
revoke all on function bank.katalog_timbang(),public.katalog_timbang(),bank.simpan_harga(uuid,integer,uuid),public.simpan_harga(uuid,integer,uuid) from public,anon,authenticated;
grant execute on function bank.katalog_timbang(),public.katalog_timbang(),bank.simpan_harga(uuid,integer,uuid),public.simpan_harga(uuid,integer,uuid) to authenticated;

create or replace function bank.baris_input(baris jsonb, jual boolean) returns table
  (material_id uuid, jumlah numeric, satuan text, harga_rp numeric)
language plpgsql stable set search_path='' as $$
declare b jsonb; m bank.material; harga text; terlihat uuid[] := '{}';
begin
  if jsonb_typeof(baris) is distinct from 'array' then
    raise sqlstate 'PT400' using message='Rincian material wajib diisi.';
  end if;
  if jsonb_array_length(baris) not between 1 and 50 then
    raise sqlstate 'PT400' using message='Masukkan 1 sampai 50 material.';
  end if;
  for b in select value from jsonb_array_elements(baris) loop
    begin
      select * into m from bank.material where id=(b->>'material')::uuid and (aktif or jual);
    exception when invalid_text_representation then
      raise sqlstate 'PT400' using message='Material tidak tersedia.';
    end;
    if m.id is null or m.id=any(terlihat) then
      raise sqlstate 'PT400' using message='Pilih material yang tersedia satu kali pada setiap transaksi.';
    end if;
    terlihat := array_append(terlihat,m.id);
    material_id := m.id;
    satuan := m.satuan;
    jumlah := bank.jumlah(b->>'jumlah',m.presisi);
    harga_rp := null;
    if not jual then
      if b ? 'harga_setor' and (b->>'harga_setor') is distinct from m.harga_setor::text then
        raise sqlstate 'PT409' using message='Harga berubah. Muat ulang katalog dan periksa setoran.';
      end if;
      harga_rp := m.harga_setor;
    end if;
    if jual then
      harga := b->>'harga_rp';
      if harga is null or harga !~ '^[0-9]{1,16}$' or harga::numeric<=0
        or round(jumlah*harga::numeric) not between 1 and 9999999999999999 then
        raise sqlstate 'PT400' using message='Harga dan nilai jual material harus berupa rupiah positif.';
      end if;
      harga_rp := harga::numeric;
    end if;
    return next;
  end loop;
end $$;

create or replace function bank.catat_setoran(kunci uuid, sesi uuid, asal text, anggota uuid, rt uuid, baris jsonb) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(sesi,asal,anggota,rt,baris);
  result jsonb; a bank.anggota; rt_id uuid := rt; s bank.setoran; b record; nomor text;
begin
  perform bank.izin('petugas');
  result := bank.mulai_permintaan(kunci,'setoran',payload);
  if result is not null then return result; end if;
  perform bank.izin_sesi(sesi);
  if asal='perorangan' and anggota is not null and rt is null then
    select x.* into a from bank.anggota x where x.id=catat_setoran.anggota and x.aktif;
    if not found then raise sqlstate 'PT400' using message='Pilih anggota aktif.'; end if;
    rt_id := a.rt_id;
  elsif asal='kolektif' and anggota is null and rt is not null then
    if not exists(select 1 from bank.rt r where r.id=catat_setoran.rt) then
      raise sqlstate 'PT400' using message='Pilih RT yang tersedia.';
    end if;
  else
    raise sqlstate 'PT400' using message='Konfirmasi asal setoran.';
  end if;
  nomor := nextval('bank.nomor_bukti')::text;
  insert into bank.setoran(nomor_bukti,sesi_id,anggota_id,rt_asal_id,kolektif,petugas_id)
    values ('BS-'||lpad(nomor,greatest(5,length(nomor)),'0'),sesi,anggota,rt_id,asal='kolektif',auth.uid()) returning * into s;
  for b in select * from bank.baris_input(baris,false) loop
    insert into bank.detail_setoran(setoran_id,material_id,jumlah,satuan,harga_setor) values (s.id,b.material_id,b.jumlah,b.satuan,b.harga_rp);
    insert into bank.mutasi_stok(material_id,satuan,delta,waktu,jenis,sumber_id,pencatat_id)
      values (b.material_id,b.satuan,b.jumlah,s.waktu,'setoran',s.id,auth.uid());
  end loop;
  return bank.akhiri_permintaan(kunci,'setoran',payload,bank.bukti_setoran(s.id));
end $$;

create or replace function bank.rincian_setoran(bukti uuid) returns jsonb
language sql stable set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id',d.id,'material_id',m.id,'material',m.nama,
    'jumlah',d.jumlah::text,'satuan',d.satuan,'presisi',m.presisi,'harga_setor',d.harga_setor) order by m.nama,d.id),'[]'::jsonb)
  from bank.detail_setoran d join bank.material m on m.id=d.material_id where d.setoran_id=bukti
$$;

-- Satu ruang latihan privat per akun. Tidak ada relasi ke transaksi atau profil RW.
create table public.latihan_saya (
  pemilik uuid primary key references auth.users(id) on delete cascade,
  revisi uuid not null,
  isi jsonb not null check (jsonb_typeof(isi)='object' and octet_length(isi::text)<=1048576)
);
alter table public.latihan_saya enable row level security;
revoke all on public.latihan_saya from public,anon,authenticated;
grant select,insert,update(isi,revisi) on public.latihan_saya to authenticated;
create policy latihan_pribadi on public.latihan_saya for all to authenticated
  using (pemilik=(select auth.uid())) with check (pemilik=(select auth.uid()));
notify pgrst, 'reload schema';
