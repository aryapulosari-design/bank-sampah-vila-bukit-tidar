-- Ruang tamu presentasi. Kode acak dikirim dalam badan RPC, bukan pada URL.
-- Tidak membaca akun, latihan pribadi, atau transaksi operasional.
create table bank.demo_tamu (
  identitas bytea primary key,
  revisi uuid not null,
  isi jsonb not null,
  berlaku_sampai timestamptz not null
);
alter table bank.demo_tamu enable row level security;
revoke all on bank.demo_tamu from public,anon,authenticated;

create function bank.ruang_demo(kode uuid, sebelumnya uuid, berikutnya uuid, dokumen jsonb)
returns jsonb language plpgsql volatile security definer set search_path='' as $$
declare
  ident bytea := sha256(uuid_send(kode));
  batas timestamptz := now() + interval '24 hours';
  hasil jsonb;
begin
  if kode is null or substr(kode::text,15,1)<>'4' then
    raise sqlstate 'PT400' using message='Kode demo tidak valid.';
  end if;
  if berikutnya is null and dokumen is null and sebelumnya is null then
    select jsonb_build_object('revisi',d.revisi,'isi',d.isi) into hasil
      from bank.demo_tamu d where d.identitas=ident and d.berlaku_sampai>now();
    return hasil;
  end if;
  if berikutnya is null or berikutnya=sebelumnya or
     jsonb_typeof(dokumen) is distinct from 'object' or octet_length(dokumen::text)>262144 or
     exists(select from unnest(array['jadwal','berita','katalog','setoran','penjualan','koreksi','laporan']) t
       where jsonb_typeof(dokumen->t) is distinct from 'array') or
     jsonb_typeof(dokumen->'awal') is distinct from 'object' or
     jsonb_typeof(dokumen->'permintaan') is distinct from 'object' then
    raise sqlstate 'PT400' using message='Data demo tidak sesuai atau melebihi 256 KiB.';
  end if;
  if sebelumnya is null then
    -- Batasi ruang aktif, termasuk bila banyak peserta mulai bersamaan.
    perform pg_advisory_xact_lock(11109025);
    delete from bank.demo_tamu d where d.berlaku_sampai<=now();
    if (select count(*) from bank.demo_tamu)>=256 then
      raise sqlstate 'PT409' using message='Ruang demo penuh. Gabung ke ruang peserta lain atau coba nanti.';
    end if;
    insert into bank.demo_tamu values(ident,berikutnya,dokumen,batas)
      on conflict do nothing;
  else
    update bank.demo_tamu d set revisi=berikutnya,isi=dokumen,berlaku_sampai=batas
      where d.identitas=ident and d.revisi=sebelumnya and d.berlaku_sampai>now();
  end if;
  if not found then
    raise sqlstate 'PT409' using message='Demo sudah berubah atau kedaluwarsa. Buka ulang demo.';
  end if;
  return jsonb_build_object('revisi',berikutnya);
end $$;

create function public.ruang_demo(kode uuid, sebelumnya uuid, berikutnya uuid, dokumen jsonb)
returns jsonb language sql volatile security invoker set search_path='' as $$
  select bank.ruang_demo(kode,sebelumnya,berikutnya,dokumen)
$$;
revoke all on function bank.ruang_demo(uuid,uuid,uuid,jsonb),public.ruang_demo(uuid,uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function bank.ruang_demo(uuid,uuid,uuid,jsonb),public.ruang_demo(uuid,uuid,uuid,jsonb) to anon,authenticated;
notify pgrst, 'reload schema';
