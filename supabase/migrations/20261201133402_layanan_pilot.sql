-- Exposed functions are invokers. Privileged implementations live in the bank schema,
-- which must remain outside the Data API's exposed schemas.
create function bank.izin(variadic peran_diizinkan text[]) returns bank.profil
language plpgsql stable set search_path='' as $$
declare p bank.profil;
begin
  select * into p from bank.profil where akun_id=auth.uid() and aktif;
  if not found or not (p.peran=any(peran_diizinkan)) then
    raise sqlstate 'PT403' using message='Akses untuk peran ini tidak tersedia.';
  end if;
  return p;
end $$;

create function bank.izin_sesi(sesi uuid) returns void
language plpgsql stable set search_path='' as $$
begin
  if not exists(select 1 from bank.petugas_sesi ps join bank.sesi_timbang s on s.id=ps.sesi_id
    where ps.sesi_id=sesi and ps.akun_id=auth.uid() and s.mulai<=now() and (s.selesai is null or s.selesai>now()))
  then raise sqlstate 'PT403' using message='Sesi timbang belum aktif atau bukan sesi tugas Anda.'; end if;
end $$;

create function bank.mulai_permintaan(kunci uuid, operasi text, payload jsonb) returns jsonb
language plpgsql volatile set search_path='' as $$
declare lama bank.permintaan;
begin
  if kunci is null then raise sqlstate 'PT400' using message='ID permintaan wajib diisi.'; end if;
  -- shortcut: satu kunci buku transaksi untuk pilot satu depo, pecah per material jika beban meningkat.
  perform pg_advisory_xact_lock(11023,1);
  select * into lama from bank.permintaan p where p.akun_id=auth.uid() and p.kunci=mulai_permintaan.kunci;
  if found and (lama.operasi,lama.payload) is distinct from (operasi,payload) then
    raise sqlstate 'PT409' using message='ID permintaan telah dipakai untuk isi yang berbeda.';
  end if;
  return lama.hasil;
end $$;

create function bank.akhiri_permintaan(kunci uuid, operasi text, payload jsonb, hasil jsonb) returns jsonb
language sql volatile set search_path='' as $$
  insert into bank.permintaan values (auth.uid(),kunci,operasi,payload,hasil) returning hasil
$$;

create function bank.jumlah(teks text, presisi smallint) returns numeric
language plpgsql immutable set search_path='' as $$
begin
  if teks is null or teks !~ '^[0-9]{1,11}([.][0-9]{1,3})?$' then
    raise sqlstate 'PT400' using message='Kuantitas harus positif dan sesuai presisi material.';
  end if;
  if teks::numeric<=0 or scale(trim_scale(teks::numeric))>presisi then
    raise sqlstate 'PT400' using message='Kuantitas harus positif dan sesuai presisi material.';
  end if;
  return teks::numeric;
end $$;

create function bank.baris_input(baris jsonb, jual boolean) returns table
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

create function bank.saldo(material uuid) returns numeric
language sql stable set search_path='' as $$
  select coalesce(sum(delta),0) from bank.mutasi_stok where material_id=material
$$;

create function bank.rincian_setoran(bukti uuid) returns jsonb
language sql stable set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id',d.id,'material_id',m.id,'material',m.nama,
    'jumlah',d.jumlah::text,'satuan',d.satuan,'presisi',m.presisi) order by m.nama,d.id),'[]'::jsonb)
  from bank.detail_setoran d join bank.material m on m.id=d.material_id where d.setoran_id=bukti
$$;

create function bank.bukti_setoran(bukti uuid) returns jsonb
language sql stable set search_path='' as $$
  select jsonb_build_object('id',s.id,'nomor_bukti',s.nomor_bukti,'waktu',s.waktu,'kolektif',s.kolektif,
    'asal',case when s.kolektif then 'Kolektif RT '||rt.nomor else a.nama end,'rt',rt.nomor,
    'petugas',p.nama,'lokasi',st.lokasi,'baris',bank.rincian_setoran(s.id),'status',coalesce(k.status,'sah'))
  from bank.setoran s join bank.rt rt on rt.id=s.rt_asal_id join bank.profil p on p.akun_id=s.petugas_id
  join bank.sesi_timbang st on st.id=s.sesi_id left join bank.anggota a on a.id=s.anggota_id
  left join lateral (select status from bank.koreksi where target_id=s.id order by waktu desc,id desc limit 1) k on true
  where s.id=bukti
$$;

create function bank.status_jual(nilai numeric, diterima numeric) returns text
language sql immutable set search_path='' as $$
  select case when diterima=0 then 'belum' when diterima<nilai then 'sebagian' else 'lunas' end
$$;

create function bank.tagihan(jual uuid) returns jsonb
language sql stable set search_path='' as $$
  select jsonb_build_object('id',p.id,'pembeli',p.pembeli,'diserahkan',p.diserahkan,
    'nilai_jual',d.nilai::text,'diterima',u.nilai::text,'sisa_tagihan',(d.nilai-u.nilai)::text,
    'status',bank.status_jual(d.nilai,u.nilai),'baris',d.baris,'pembayaran',u.baris)
  from bank.penjualan p
  cross join lateral (
    select sum(j.nilai_rp) nilai,jsonb_agg(jsonb_build_object('material',m.nama,'jumlah',j.jumlah::text,
      'satuan',j.satuan,'harga_rp',j.harga_rp::text,'nilai_rp',j.nilai_rp::text) order by m.nama) baris
    from bank.detail_jual j join bank.material m on m.id=j.material_id where j.penjualan_id=p.id
  ) d
  cross join lateral (
    select coalesce(sum(b.nominal_rp),0) nilai,
      coalesce(jsonb_agg(jsonb_build_object('id',b.id,'diterima',b.diterima,'nominal_rp',b.nominal_rp::text,'referensi',b.referensi)
        order by b.diterima,b.id),'[]'::jsonb) baris
    from bank.pembayaran b where b.penjualan_id=p.id
  ) u where p.id=jual
$$;

create function bank.agregat(bulan date) returns jsonb
language sql stable set search_path='' as $$
  with batas as (
    select bulan::timestamp at time zone 'Asia/Jakarta' awal,
      (bulan+interval '1 month') at time zone 'Asia/Jakarta' akhir
  ), masuk as (
    select m.nama,d.satuan,sum(d.jumlah) jumlah
    from bank.setoran s join bank.detail_setoran d on d.setoran_id=s.id join bank.material m on m.id=d.material_id,batas b
    where s.waktu>=b.awal and s.waktu<b.akhir group by m.nama,d.satuan
  ), stok as (
    select m.nama,d.satuan,
      coalesce(sum(d.delta) filter (where d.waktu<b.awal),0) awal,
      sum(d.delta) akhir
    from bank.mutasi_stok d join bank.material m on m.id=d.material_id,batas b
    where d.waktu<b.akhir group by m.nama,d.satuan
  )
  select jsonb_build_object(
    'total_setoran',(select count(*) from bank.setoran s,batas b where s.waktu>=b.awal and s.waktu<b.akhir),
    'nilai_penjualan',coalesce((select sum(d.nilai_rp) from bank.penjualan p join bank.detail_jual d on d.penjualan_id=p.id,batas b
      where p.diserahkan>=b.awal and p.diserahkan<b.akhir),0)::text,
    'penerimaan',coalesce((select sum(p.nominal_rp) from bank.pembayaran p,batas b where p.diterima>=b.awal and p.diterima<b.akhir),0)::text,
    'material',coalesce((select jsonb_agg(jsonb_build_object('nama',nama,'satuan',satuan,'jumlah',jumlah::text) order by nama) from masuk),'[]'::jsonb),
    'stok',coalesce((select jsonb_agg(jsonb_build_object('nama',nama,'satuan',satuan,'awal',awal::text,'akhir',akhir::text) order by nama) from stok),'[]'::jsonb)
  )
$$;

create function bank.konteks_akun() returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare p bank.profil; result jsonb;
begin
  p := bank.izin('warga','petugas','bendahara');
  select jsonb_build_object('id',p.akun_id,'nama',p.nama,'peran',p.peran,'anggota_id',p.anggota_id,
    'nomor',a.nomor,'rt',r.nomor) into result
  from (select 1) seed left join bank.anggota a on a.id=p.anggota_id left join bank.rt r on r.id=a.rt_id;
  if p.peran='petugas' then
    result := result || jsonb_build_object(
      'rt_list',(select coalesce(jsonb_agg(to_jsonb(r) order by r.nomor),'[]'::jsonb) from bank.rt r),
      'sesi',(select coalesce(jsonb_agg(to_jsonb(s) order by s.mulai desc),'[]'::jsonb) from bank.sesi_timbang s
        join bank.petugas_sesi ps on ps.sesi_id=s.id where ps.akun_id=p.akun_id
          and s.mulai<=now() and (s.selesai is null or s.selesai>now())));
  end if;
  return result;
end $$;

create function bank.cari_anggota(teks text, sesi uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare q text := btrim(coalesce(teks,'')); result jsonb;
begin
  perform bank.izin('petugas');
  perform bank.izin_sesi(sesi);
  if length(q) not between 2 and 80 then return '[]'::jsonb; end if;
  select coalesce(jsonb_agg(to_jsonb(a) order by a.nama,a.rt,a.nomor),'[]'::jsonb) into result from (
    select a.id,a.nama,a.nomor,r.nomor rt from bank.anggota a join bank.rt r on r.id=a.rt_id
    where a.aktif and (strpos(lower(a.nama),lower(q))>0 or strpos(lower(a.nomor),lower(q))>0)
    order by a.nama,r.nomor,a.nomor limit 20
  ) a;
  return result;
end $$;

create function bank.status_permintaan(kunci uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
  perform bank.izin('petugas','bendahara');
  select p.hasil into result from bank.permintaan p where p.akun_id=auth.uid() and p.kunci=status_permintaan.kunci;
  return result;
end $$;

create function bank.buka_bukti(id uuid) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare p bank.profil; result jsonb;
begin
  p := bank.izin('warga','petugas','bendahara');
  select bank.bukti_setoran(s.id) into result from bank.setoran s where s.id=buka_bukti.id
    and (p.peran='bendahara' or (p.peran='warga' and s.anggota_id=p.anggota_id)
      or (p.peran='petugas' and exists(select 1 from bank.petugas_sesi ps where ps.sesi_id=s.sesi_id and ps.akun_id=p.akun_id)));
  if result is null then raise sqlstate 'PT404' using message='Bukti tidak tersedia.'; end if;
  return result;
end $$;

create function bank.catat_setoran(kunci uuid, sesi uuid, asal text, anggota uuid, rt uuid, baris jsonb) returns jsonb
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
    insert into bank.detail_setoran(setoran_id,material_id,jumlah,satuan) values (s.id,b.material_id,b.jumlah,b.satuan);
    insert into bank.mutasi_stok(material_id,satuan,delta,waktu,jenis,sumber_id,pencatat_id)
      values (b.material_id,b.satuan,b.jumlah,s.waktu,'setoran',s.id,auth.uid());
  end loop;
  return bank.akhiri_permintaan(kunci,'setoran',payload,bank.bukti_setoran(s.id));
end $$;

create function bank.catat_stok_awal(kunci uuid, tanggal timestamptz, material uuid, kuantitas text, sumber text) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(tanggal,material,kuantitas,sumber);
  result jsonb; m bank.material; mutasi uuid; qty numeric;
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'stok_awal',payload);
  if result is not null then return result; end if;
  select x.* into m from bank.material x where x.id=catat_stok_awal.material;
  if not found or tanggal is null or not isfinite(tanggal) or coalesce(length(btrim(sumber)),0) not between 1 and 300 then
    raise sqlstate 'PT400' using message='Isi material, tanggal, dan sumber hitung stok awal.';
  end if;
  if exists(select 1 from bank.mutasi_stok x where x.material_id=material and (x.jenis='awal' or x.waktu<tanggal)) then
    raise sqlstate 'PT409' using message='Stok awal sudah ada atau tanggalnya sesudah mutasi pertama.';
  end if;
  qty := case when kuantitas ~ '^0{1,11}([.]0{1,3})?$' then 0 else bank.jumlah(kuantitas,m.presisi) end;
  mutasi := gen_random_uuid();
  insert into bank.mutasi_stok(id,material_id,satuan,delta,waktu,jenis,sumber_id,pencatat_id,alasan)
    values (mutasi,m.id,m.satuan,qty,tanggal,'awal',mutasi,auth.uid(),btrim(sumber));
  return bank.akhiri_permintaan(kunci,'stok_awal',payload,jsonb_build_object('id',mutasi,'jumlah',qty::text));
end $$;

create function bank.catat_penjualan(kunci uuid, pembeli text, waktu timestamptz, baris jsonb) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(pembeli,waktu,baris);
  result jsonb; jual uuid; b record;
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'penjualan',payload);
  if result is not null then return result; end if;
  if waktu is null or not isfinite(waktu) or coalesce(length(btrim(pembeli)),0) not between 1 and 160 then
    raise sqlstate 'PT400' using message='Isi pembeli dan tanggal penyerahan.';
  end if;
  insert into bank.penjualan(pembeli,diserahkan,pembuat_id) values (btrim(pembeli),waktu,auth.uid()) returning id into jual;
  for b in select * from bank.baris_input(baris,true) loop
    if bank.saldo(b.material_id)<b.jumlah then
      raise sqlstate 'PT409' using message='Stok berubah atau tidak mencukupi. Periksa stok terbaru.';
    end if;
    insert into bank.detail_jual(penjualan_id,material_id,jumlah,satuan,harga_rp)
      values (jual,b.material_id,b.jumlah,b.satuan,b.harga_rp);
    insert into bank.mutasi_stok(material_id,satuan,delta,waktu,jenis,sumber_id,pencatat_id)
      values (b.material_id,b.satuan,-b.jumlah,waktu,'penjualan',jual,auth.uid());
  end loop;
  return bank.akhiri_permintaan(kunci,'penjualan',payload,bank.tagihan(jual));
end $$;

create function bank.catat_pembayaran(kunci uuid, penjualan uuid, waktu timestamptz, nominal numeric, referensi text) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(penjualan,waktu,nominal,referensi);
  result jsonb; tagihan jsonb; bayar uuid;
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'pembayaran',payload);
  if result is not null then return result; end if;
  tagihan := bank.tagihan(penjualan);
  if tagihan is null then raise sqlstate 'PT404' using message='Penjualan tidak tersedia.'; end if;
  if nominal is null or nominal in ('NaN','Infinity','-Infinity') or nominal<>trunc(nominal) or nominal<=0
    or nominal>9999999999999999 or waktu is null or not isfinite(waktu) or waktu<(tagihan->>'diserahkan')::timestamptz
    or coalesce(length(btrim(referensi)),0) not between 1 and 160 then
    raise sqlstate 'PT400' using message='Isi nominal rupiah positif, tanggal setelah penyerahan, dan referensi bukti.';
  end if;
  if nominal>(tagihan->>'sisa_tagihan')::numeric then
    raise sqlstate 'PT409' using message='Pembayaran melebihi sisa tagihan.';
  end if;
  insert into bank.pembayaran(penjualan_id,diterima,nominal_rp,referensi,pembuat_id)
    values (penjualan,waktu,nominal,btrim(referensi),auth.uid()) returning id into bayar;
  result := bank.tagihan(penjualan)||jsonb_build_object('pembayaran_id',bayar);
  return bank.akhiri_permintaan(kunci,'pembayaran',payload,result);
end $$;

create function bank.ajukan_koreksi(kunci uuid, target uuid, alasan text, usulan jsonb) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(target,alasan,usulan);
  result jsonb; bukti jsonb; daftar jsonb := '[]'; b jsonb; d record; qty numeric; koreksi uuid; ids uuid[] := '{}';
begin
  perform bank.izin('petugas');
  result := bank.mulai_permintaan(kunci,'ajukan_koreksi',payload);
  if result is not null then return result; end if;
  bukti := bank.buka_bukti(target);
  if exists(select 1 from bank.koreksi where target_id=target and status='menunggu') then
    raise sqlstate 'PT409' using message='Bukti ini sudah memiliki koreksi menunggu pemeriksaan.';
  end if;
  if coalesce(length(btrim(alasan)),0) not between 1 and 500 or jsonb_typeof(usulan) is distinct from 'array' then
    raise sqlstate 'PT400' using message='Masukkan alasan dan rincian berat baru.';
  end if;
  if jsonb_array_length(usulan) not between 1 and 50 then
    raise sqlstate 'PT400' using message='Pilih baris yang akan dikoreksi.';
  end if;
  for b in select value from jsonb_array_elements(usulan) loop
    select p.id,p.jumlah,m.presisi into d from bank.detail_setoran p join bank.material m on m.id=p.material_id
      where p.setoran_id=target and p.id::text=b->>'detail_id';
    if not found or d.id=any(ids) then raise sqlstate 'PT400' using message='Baris koreksi tidak tersedia.'; end if;
    qty := bank.jumlah(b->>'jumlah',d.presisi);
    ids := array_append(ids,d.id);
    if qty<>d.jumlah then
      daftar := daftar||jsonb_build_array(jsonb_build_object('detail_id',d.id,'jumlah',qty::text));
    end if;
  end loop;
  if daftar='[]'::jsonb then raise sqlstate 'PT400' using message='Berat baru harus berbeda.'; end if;
  insert into bank.koreksi(target_id,sebelum,usulan,alasan,pengusul_id)
    values (target,bukti->'baris',daftar,btrim(alasan),auth.uid()) returning id into koreksi;
  return bank.akhiri_permintaan(kunci,'ajukan_koreksi',payload,jsonb_build_object('id',koreksi,'status','menunggu'));
end $$;

create function bank.putuskan_koreksi(kunci uuid, id uuid, setujui boolean, alasan text) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(id,setujui,alasan);
  result jsonb; k bank.koreksi; d bank.detail_setoran; b jsonb; qty numeric; delta numeric; tanggal_setor timestamptz;
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'putuskan_koreksi',payload);
  if result is not null then return result; end if;
  select * into k from bank.koreksi x where x.id=putuskan_koreksi.id;
  if not found then raise sqlstate 'PT404' using message='Koreksi tidak tersedia.'; end if;
  if k.status<>'menunggu' then raise sqlstate 'PT409' using message='Koreksi sudah diperiksa.'; end if;
  if setujui is null or coalesce(length(btrim(alasan)),0) not between 1 and 500 then
    raise sqlstate 'PT400' using message='Isi alasan keputusan.';
  end if;
  if setujui then
    select waktu into tanggal_setor from bank.setoran where bank.setoran.id=k.target_id;
    for b in select value from jsonb_array_elements(k.usulan) loop
      select * into d from bank.detail_setoran x where x.id=(b->>'detail_id')::uuid and x.setoran_id=k.target_id;
      qty := (b->>'jumlah')::numeric;
      delta := qty-d.jumlah;
      if bank.saldo(d.material_id)+delta<0 then
        raise sqlstate 'PT409' using message='Koreksi membuat stok negatif. Periksa catatan timbang dan penjualan.';
      end if;
      update bank.detail_setoran x set jumlah=qty where x.id=d.id;
      insert into bank.mutasi_stok(material_id,satuan,delta,waktu,jenis,sumber_id,pencatat_id,alasan)
        values (d.material_id,d.satuan,delta,tanggal_setor,'koreksi',k.id,auth.uid(),k.alasan);
    end loop;
  end if;
  update bank.koreksi x set status=case when setujui then 'disetujui' else 'ditolak' end,
    pemeriksa_id=auth.uid(),diperiksa=now(),alasan_keputusan=btrim(putuskan_koreksi.alasan)
    where x.id=k.id returning to_jsonb(x) into result;
  return bank.akhiri_permintaan(kunci,'putuskan_koreksi',payload,result);
end $$;

create function bank.pratinjau_laporan(periode date) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare r integer; isi jsonb;
begin
  perform bank.izin('bendahara');
  if periode is null or extract(day from periode)<>1 or not isfinite(periode) then
    raise sqlstate 'PT400' using message='Periode harus berupa tanggal awal bulan.';
  end if;
  isi := bank.agregat(periode);
  select coalesce(max(revisi),0)+1 into r from bank.laporan_terbit l where l.periode=pratinjau_laporan.periode;
  return jsonb_build_object('periode',periode,'agregat',isi,'revisi',r,'versi',md5(isi::text||r::text));
end $$;

create function bank.terbitkan_laporan(kunci uuid, periode date, versi text, alasan text) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare
  payload jsonb := jsonb_build_array(periode,versi,alasan);
  result jsonb; pratinjau jsonb; r integer;
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'terbit_laporan',payload);
  if result is not null then return result; end if;
  pratinjau := bank.pratinjau_laporan(periode);
  if pratinjau->>'versi' is distinct from versi then
    raise sqlstate 'PT409' using message='Data laporan berubah. Buka pratinjau terbaru.';
  end if;
  r := (pratinjau->>'revisi')::integer;
  if r>1 and coalesce(length(btrim(alasan)),0) not between 1 and 500 then
    raise sqlstate 'PT400' using message='Alasan revisi wajib diisi.';
  end if;
  insert into bank.laporan_terbit as l(periode,revisi,agregat,alasan_revisi,penerbit_id)
    values (periode,r,(pratinjau->'agregat')-'stok',case when r>1 then btrim(alasan) end,auth.uid())
    returning jsonb_build_object('periode',l.periode,'revisi',l.revisi,'terbit',l.terbit,'agregat',l.agregat) into result;
  return bank.akhiri_permintaan(kunci,'terbit_laporan',payload,result);
end $$;

create function bank.buku(halaman text, periode date, mulai integer) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare p bank.profil; result jsonb;
begin
  p := bank.izin('petugas','bendahara');
  if mulai is null or mulai<0 then raise sqlstate 'PT400' using message='Halaman tidak valid.'; end if;
  if halaman='setoran' then
    select coalesce(jsonb_agg(bank.bukti_setoran(x.id) order by x.waktu desc,x.id),'[]'::jsonb) into result from (
      select s.id,s.waktu from bank.setoran s where
        (p.peran='bendahara' or exists(select 1 from bank.petugas_sesi ps where ps.sesi_id=s.sesi_id and ps.akun_id=p.akun_id))
        and (periode is null or date_trunc('month',s.waktu at time zone 'Asia/Jakarta')::date=periode)
        order by s.waktu desc,s.id offset mulai limit 50
    ) x;
    return result;
  end if;
  perform bank.izin('bendahara');
  case halaman
    when 'penjualan' then
      return (select coalesce(jsonb_agg(bank.tagihan(x.id) order by x.diserahkan desc,x.id),'[]'::jsonb) from (
       select id,diserahkan from bank.penjualan p where periode is null or date_trunc('month',p.diserahkan at time zone 'Asia/Jakarta')::date=periode
       order by diserahkan desc,id offset mulai limit 50) x);
    when 'koreksi' then
      return (select coalesce(jsonb_agg(to_jsonb(x) order by x.waktu desc,x.id),'[]'::jsonb) from (
       select k.*,s.nomor_bukti,p.nama pengusul,pp.nama pemeriksa from bank.koreksi k join bank.setoran s on s.id=k.target_id
       join bank.profil p on p.akun_id=k.pengusul_id left join bank.profil pp on pp.akun_id=k.pemeriksa_id
       order by k.waktu desc,k.id offset mulai limit 50) x);
    when 'laporan' then
      return (select coalesce(jsonb_agg(to_jsonb(x) order by x.periode desc,x.revisi desc),'[]'::jsonb) from (
        select l.periode,l.revisi,l.alasan_revisi,l.terbit,p.nama penerbit,l.agregat
        from bank.laporan_terbit l join bank.profil p on p.akun_id=l.penerbit_id
        order by l.periode desc,l.revisi desc offset mulai limit 50) x);
    when 'material' then
      return (select coalesce(jsonb_agg(to_jsonb(x) order by x.nama),'[]'::jsonb) from bank.material x);
    when 'jadwal' then
      return (select coalesce(jsonb_agg(to_jsonb(x) order by x.mulai desc),'[]'::jsonb) from
        (select * from bank.jadwal order by mulai desc,id offset mulai limit 50) x);
    when 'berita' then
      return (select coalesce(jsonb_agg(to_jsonb(x) order by x.tanggal desc),'[]'::jsonb) from
        (select * from bank.berita order by tanggal desc,id offset mulai limit 50) x);
    else raise sqlstate 'PT400' using message='Bagian buku tidak tersedia.';
  end case;
end $$;

create function bank.simpan_jadwal(id uuid, mulai timestamptz, lokasi text, kontak_resmi text, status text, kunci uuid) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare result jsonb; payload jsonb := jsonb_build_array(id,mulai,lokasi,kontak_resmi,status);
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'simpan_jadwal',payload);
  if result is not null then return result; end if;
  if mulai is null or not isfinite(mulai) or coalesce(length(btrim(lokasi)),0) not between 1 and 180 or
    coalesce(length(kontak_resmi),0)>150 or status is null or status not in ('draf','terjadwal','ditunda','selesai')
    then raise sqlstate 'PT400' using message='Isi jadwal dengan tanggal, lokasi dan status yang valid.'; end if;
  if id is null then
    insert into bank.jadwal as j(mulai,lokasi,kontak_resmi,status)
      values (mulai,btrim(lokasi),btrim(coalesce(kontak_resmi,'')),status) returning to_jsonb(j) into result;
  else
    update bank.jadwal j set mulai=simpan_jadwal.mulai,lokasi=btrim(simpan_jadwal.lokasi),
      kontak_resmi=btrim(coalesce(simpan_jadwal.kontak_resmi,'')),status=simpan_jadwal.status
      where j.id=simpan_jadwal.id returning to_jsonb(j) into result;
  end if;
  if result is null then raise sqlstate 'PT404' using message='Jadwal tidak tersedia.'; end if;
  return bank.akhiri_permintaan(kunci,'simpan_jadwal',payload,result);
end $$;

create function bank.simpan_material(id uuid, nama text, satuan text, presisi integer, aktif boolean, kunci uuid) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare result jsonb; payload jsonb := jsonb_build_array(id,nama,satuan,presisi,aktif);
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'simpan_material',payload);
  if result is not null then return result; end if;
  if coalesce(length(btrim(nama)),0) not between 1 and 80 or coalesce(length(btrim(satuan)),0) not between 1 and 20
    or presisi is null or presisi not between 0 and 3 or aktif is null then
    raise sqlstate 'PT400' using message='Isi nama, satuan dan presisi 0 sampai 3.';
  end if;
  if id is null then
    insert into bank.material as m(nama,satuan,presisi,aktif) values (btrim(nama),btrim(satuan),presisi,aktif)
      returning to_jsonb(m) into result;
  else
    if not exists(select 1 from bank.material m where m.id=simpan_material.id and m.satuan=btrim(simpan_material.satuan)) then
      raise sqlstate 'PT409' using message='Satuan material lama tetap. Buat material baru untuk satuan berbeda.';
    end if;
    update bank.material m set nama=btrim(simpan_material.nama),presisi=simpan_material.presisi,aktif=simpan_material.aktif
      where m.id=simpan_material.id returning to_jsonb(m) into result;
  end if;
  return bank.akhiri_permintaan(kunci,'simpan_material',payload,result);
exception when unique_violation then raise sqlstate 'PT409' using message='Nama material sudah dipakai.';
end $$;

create function bank.simpan_berita(id uuid, judul text, url text, tanggal date, terbit boolean, kunci uuid) returns jsonb
language plpgsql volatile security definer set search_path='' as $$
declare result jsonb; payload jsonb := jsonb_build_array(id,judul,url,tanggal,terbit);
begin
  perform bank.izin('bendahara');
  result := bank.mulai_permintaan(kunci,'simpan_berita',payload);
  if result is not null then return result; end if;
  if coalesce(length(btrim(judul)),0) not between 1 and 180 or url is null or url !~ '^https://rw11merjosari[.]org/[^[:space:]]+$' or
    length(url)>400 or tanggal is null or not isfinite(tanggal) or terbit is null then
    raise sqlstate 'PT400' using message='Isi judul, tanggal, dan tautan HTTPS dari situs RW XI.';
  end if;
  if id is null then
    insert into bank.berita as b(judul,url,tanggal,terbit) values (btrim(judul),url,tanggal,terbit) returning to_jsonb(b) into result;
  else
    update bank.berita b set judul=btrim(simpan_berita.judul),url=simpan_berita.url,tanggal=simpan_berita.tanggal,terbit=simpan_berita.terbit
      where b.id=simpan_berita.id returning to_jsonb(b) into result;
  end if;
  if result is null then raise sqlstate 'PT404' using message='Berita tidak tersedia.'; end if;
  return bank.akhiri_permintaan(kunci,'simpan_berita',payload,result);
end $$;

create function bank.riwayat_saya() returns table(id uuid,waktu timestamptz,bukti jsonb)
language sql stable security definer set search_path='' as $$
  select s.id,s.waktu,bank.bukti_setoran(s.id)
  from bank.profil p join bank.setoran s on s.anggota_id=p.anggota_id
  where p.akun_id=auth.uid() and p.aktif and p.peran='warga'
$$;
create function bank.stok_internal() returns table
  (material_id uuid,nama text,satuan text,jumlah numeric,presisi smallint,aktif boolean)
language sql stable security definer set search_path='' as $$
  select m.id,m.nama,m.satuan,coalesce(sum(s.delta),0),m.presisi,m.aktif
  from bank.material m left join bank.mutasi_stok s on s.material_id=m.id
  where exists (select 1 from bank.profil p where p.akun_id=auth.uid() and p.aktif and p.peran='bendahara')
  group by m.id
$$;
create view public.riwayat_saya with (security_invoker=true) as select * from bank.riwayat_saya();
create view public.stok_internal with (security_invoker=true) as select * from bank.stok_internal();
revoke all on public.riwayat_saya,public.stok_internal from public,anon,authenticated;
grant select on public.riwayat_saya,public.stok_internal to authenticated;

revoke all on all functions in schema bank from public,anon,authenticated;
grant execute on function bank.riwayat_saya(),bank.stok_internal() to authenticated;

create function public.konteks_akun() returns jsonb
language sql stable security invoker set search_path='' as $$ select bank.konteks_akun() $$;
revoke all on function public.konteks_akun() from public,anon,authenticated;
grant execute on function bank.konteks_akun(),public.konteks_akun() to authenticated;

create function public.cari_anggota(teks text, sesi uuid) returns jsonb
language sql stable security invoker set search_path='' as $$ select bank.cari_anggota(teks,sesi) $$;
revoke all on function public.cari_anggota(text,uuid) from public,anon,authenticated;
grant execute on function bank.cari_anggota(text,uuid),public.cari_anggota(text,uuid) to authenticated;

create function public.status_permintaan(kunci uuid) returns jsonb
language sql stable security invoker set search_path='' as $$ select bank.status_permintaan(kunci) $$;
revoke all on function public.status_permintaan(uuid) from public,anon,authenticated;
grant execute on function bank.status_permintaan(uuid),public.status_permintaan(uuid) to authenticated;

create function public.buka_bukti(id uuid) returns jsonb
language sql stable security invoker set search_path='' as $$ select bank.buka_bukti(id) $$;
revoke all on function public.buka_bukti(uuid) from public,anon,authenticated;
grant execute on function bank.buka_bukti(uuid),public.buka_bukti(uuid) to authenticated;

create function public.catat_setoran(kunci uuid, sesi uuid, asal text, anggota uuid, rt uuid, baris jsonb) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.catat_setoran(kunci,sesi,asal,anggota,rt,baris) $$;
revoke all on function public.catat_setoran(uuid,uuid,text,uuid,uuid,jsonb) from public,anon,authenticated;
grant execute on function bank.catat_setoran(uuid,uuid,text,uuid,uuid,jsonb),public.catat_setoran(uuid,uuid,text,uuid,uuid,jsonb) to authenticated;

create function public.catat_stok_awal(kunci uuid, tanggal timestamptz, material uuid, kuantitas text, sumber text) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.catat_stok_awal(kunci,tanggal,material,kuantitas,sumber) $$;
revoke all on function public.catat_stok_awal(uuid,timestamptz,uuid,text,text) from public,anon,authenticated;
grant execute on function bank.catat_stok_awal(uuid,timestamptz,uuid,text,text),public.catat_stok_awal(uuid,timestamptz,uuid,text,text) to authenticated;

create function public.catat_penjualan(kunci uuid, pembeli text, waktu timestamptz, baris jsonb) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.catat_penjualan(kunci,pembeli,waktu,baris) $$;
revoke all on function public.catat_penjualan(uuid,text,timestamptz,jsonb) from public,anon,authenticated;
grant execute on function bank.catat_penjualan(uuid,text,timestamptz,jsonb),public.catat_penjualan(uuid,text,timestamptz,jsonb) to authenticated;

create function public.catat_pembayaran(kunci uuid, penjualan uuid, waktu timestamptz, nominal numeric, referensi text) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.catat_pembayaran(kunci,penjualan,waktu,nominal,referensi) $$;
revoke all on function public.catat_pembayaran(uuid,uuid,timestamptz,numeric,text) from public,anon,authenticated;
grant execute on function bank.catat_pembayaran(uuid,uuid,timestamptz,numeric,text),public.catat_pembayaran(uuid,uuid,timestamptz,numeric,text) to authenticated;

create function public.ajukan_koreksi(kunci uuid, target uuid, alasan text, usulan jsonb) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.ajukan_koreksi(kunci,target,alasan,usulan) $$;
revoke all on function public.ajukan_koreksi(uuid,uuid,text,jsonb) from public,anon,authenticated;
grant execute on function bank.ajukan_koreksi(uuid,uuid,text,jsonb),public.ajukan_koreksi(uuid,uuid,text,jsonb) to authenticated;

create function public.putuskan_koreksi(kunci uuid, id uuid, setujui boolean, alasan text) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.putuskan_koreksi(kunci,id,setujui,alasan) $$;
revoke all on function public.putuskan_koreksi(uuid,uuid,boolean,text) from public,anon,authenticated;
grant execute on function bank.putuskan_koreksi(uuid,uuid,boolean,text),public.putuskan_koreksi(uuid,uuid,boolean,text) to authenticated;

create function public.pratinjau_laporan(periode date) returns jsonb
language sql stable security invoker set search_path='' as $$ select bank.pratinjau_laporan(periode) $$;
revoke all on function public.pratinjau_laporan(date) from public,anon,authenticated;
grant execute on function bank.pratinjau_laporan(date),public.pratinjau_laporan(date) to authenticated;

create function public.terbitkan_laporan(kunci uuid, periode date, versi text, alasan text) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.terbitkan_laporan(kunci,periode,versi,alasan) $$;
revoke all on function public.terbitkan_laporan(uuid,date,text,text) from public,anon,authenticated;
grant execute on function bank.terbitkan_laporan(uuid,date,text,text),public.terbitkan_laporan(uuid,date,text,text) to authenticated;

create function public.buku(halaman text, periode date, mulai integer) returns jsonb
language sql stable security invoker set search_path='' as $$ select bank.buku(halaman,periode,mulai) $$;
revoke all on function public.buku(text,date,integer) from public,anon,authenticated;
grant execute on function bank.buku(text,date,integer),public.buku(text,date,integer) to authenticated;

create function public.simpan_jadwal(id uuid, mulai timestamptz, lokasi text, kontak_resmi text, status text, kunci uuid) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.simpan_jadwal(id,mulai,lokasi,kontak_resmi,status,kunci) $$;
revoke all on function public.simpan_jadwal(uuid,timestamptz,text,text,text,uuid) from public,anon,authenticated;
grant execute on function bank.simpan_jadwal(uuid,timestamptz,text,text,text,uuid),public.simpan_jadwal(uuid,timestamptz,text,text,text,uuid) to authenticated;

create function public.simpan_material(id uuid, nama text, satuan text, presisi integer, aktif boolean, kunci uuid) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.simpan_material(id,nama,satuan,presisi,aktif,kunci) $$;
revoke all on function public.simpan_material(uuid,text,text,integer,boolean,uuid) from public,anon,authenticated;
grant execute on function bank.simpan_material(uuid,text,text,integer,boolean,uuid),public.simpan_material(uuid,text,text,integer,boolean,uuid) to authenticated;

create function public.simpan_berita(id uuid, judul text, url text, tanggal date, terbit boolean, kunci uuid) returns jsonb
language sql volatile security invoker set search_path='' as $$ select bank.simpan_berita(id,judul,url,tanggal,terbit,kunci) $$;
revoke all on function public.simpan_berita(uuid,text,text,date,boolean,uuid) from public,anon,authenticated;
grant execute on function bank.simpan_berita(uuid,text,text,date,boolean,uuid),public.simpan_berita(uuid,text,text,date,boolean,uuid) to authenticated;
