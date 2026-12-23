-- Tambahan untuk layanan per nasabah. Tidak mengubah bukti atau saldo pilot.
alter table bank.profil drop constraint profil_peran_check;
alter table bank.profil add constraint profil_peran_check check (peran in ('warga','petugas','bendahara','rt','rw'));
create table bank.tugas_rt (
  akun uuid primary key references bank.profil, wilayah uuid not null references bank.rt
);
create table bank.keanggotaan (
  anggota uuid references bank.anggota, mulai date not null, wilayah uuid not null references bank.rt,
  status text not null check(status in ('Aktif','Nonaktif','Ditutup')), alasan text not null,
  primary key (anggota,mulai)
);
insert into bank.keanggotaan select id,'1900-01-01',rt_id,case when aktif then 'Aktif' else 'Nonaktif' end,'Data pilot' from bank.anggota;
create table bank.tarif (
  jenis uuid references bank.material, mulai date not null, harga integer not null check(harga between 1 and 10000000),
  umum boolean not null default false, primary key (jenis,mulai)
);
create table bank.arsip (
  kode text primary key check(kode ~ '^[A-Za-z0-9_-]{3,64}$'), tanggal date not null, sumber text not null,
  tertulis bigint not null check(tertulis>0), baris jsonb not null, pemeriksa uuid not null references bank.profil,
  disetujui timestamptz not null default now(), unique(tanggal,sumber)
);
create table bank.nama_arsip (
  arsip text references bank.arsip, posisi smallint check(posisi>0), baku text not null,
  alasan text not null, primary key(arsip,posisi)
);
create table bank.kiriman (
  kode text primary key, rt text not null references bank.rt(nomor), tanggal date not null,
  pengirim text not null, kirim jsonb not null, terima jsonb, diperiksa date, penerima text, alasan text,
  status text not null default 'Dikirim' check (status in ('Dikirim','Selisih','Disahkan','Dikembalikan'))
);
create table bank.titipan (
  kode text primary key, nasabah text not null references bank.anggota(nomor), rt text not null references bank.rt(nomor),
  tanggal date not null, sumber text not null, petugas text not null, dibuat timestamptz not null default now(),
  baris jsonb not null, kiriman text references bank.kiriman, sah date, batal date,
  status text not null check(status in ('Draf','Menunggu Verifikasi','Perlu Koreksi','Disahkan','Dibatalkan')),
  check((sah is not null)=(status='Disahkan')), check(sah>=tanggal)
);
create index titipan_nasabah on bank.titipan(nasabah,tanggal);
create index titipan_wilayah on bank.titipan(rt,tanggal);
create index titipan_kiriman on bank.titipan(kiriman);
create table bank.tautan_arsip (
  arsip text references bank.arsip, bukti text unique references bank.titipan, primary key(arsip,bukti)
);
create table bank.kantong (
  kode text primary key, titik text not null, lokasi text not null, rt text not null references bank.rt(nomor),
  tanggal date not null, jam time not null, petugas text not null, jenis text not null references bank.material(nama),
  gram integer not null check(gram>0), nasabah text references bank.anggota(nomor), bukti text unique references bank.titipan
);
create index kantong_rt on bank.kantong(rt,tanggal);
create table bank.jurnal (
  ref text primary key check(length(btrim(ref)) between 2 and 100), tanggal date not null,
  nasabah text references bank.anggota(nomor), kategori text not null,
  tabungan bigint not null default 0, kas bigint not null default 0,
  keterangan text not null, sumber text not null, petugas text not null,
  bukti text references bank.titipan, urut bigint generated always as identity,
  check(nasabah is not null or tabungan=0), check(tabungan<>0 or kas<>0),
  check(kategori<>'Penarikan' or (kas=tabungan and kas<0))
);
create unique index kredit_per_bukti on bank.jurnal(bukti) where kategori='Setoran';
create unique index awal_tabungan on bank.jurnal(nasabah) where kategori='Saldo awal';
create unique index awal_kas on bank.jurnal(kategori) where kategori='Kas awal';
create index jurnal_anggota on bank.jurnal(nasabah,tanggal);
create table bank.aduan (
  id bigint generated always as identity primary key, bukti text not null references bank.titipan,
  alasan text not null, waktu timestamptz default now(), keputusan text
);
create table bank.jadwal_rt (
  id uuid primary key references bank.jadwal, rt text not null references bank.rt(nomor),
  penanggung text not null, catatan text
);
create table bank.tutup (bulan date primary key, petugas uuid not null references bank.profil);
create table bank.jejak (
  id bigint generated always as identity primary key, waktu timestamptz not null default now(),
  akun uuid, pelaku text, objek text not null, sebelum jsonb, sesudah jsonb, alasan text
);
create table bank.kunjungan (
  id bigint generated always as identity primary key, tanggal date not null default (now() at time zone 'Asia/Jakarta')::date,
  halaman text not null, sesi uuid not null, perangkat uuid not null
);
create index kunjungan_tanggal on bank.kunjungan(tanggal);
create sequence bank.no_layanan;
create sequence bank.no_kiriman;
create function bank.audit_rw() returns trigger language plpgsql security definer set search_path='' as $$
begin
  insert into bank.jejak(akun,pelaku,objek,sebelum,sesudah,alasan)
  values(auth.uid(),(select nama from bank.profil where akun_id=auth.uid()),tg_table_name,to_jsonb(old),to_jsonb(new),
    nullif(current_setting('bank.alasan',true),''));
  return new;
end $$;
do $$
declare t text;
begin
  foreach t in array array['tugas_rt','keanggotaan','tarif','arsip','nama_arsip','kiriman','titipan','tautan_arsip','kantong','jurnal','aduan','jadwal_rt','tutup','jejak','kunjungan'] loop
    execute format('alter table bank.%I enable row level security',t);
    execute format('revoke all on bank.%I from public,anon,authenticated',t);
  end loop;
  foreach t in array array['tugas_rt','keanggotaan','tarif','arsip','nama_arsip','kiriman','titipan','tautan_arsip','kantong','jurnal','aduan','jadwal_rt','tutup','pembayaran','penjualan','mutasi_stok','jadwal','material'] loop
    execute format('create trigger riwayat_rw after insert or update on bank.%I for each row execute function bank.audit_rw()',t);
  end loop;
end $$;
-- Satu pembayaran pengepul selalu dibaca dari buku pilot. Tidak disalin saat migrasi.
create view bank.buku_rw as
  select ref,tanggal,nasabah,kategori,tabungan,kas,keterangan,sumber,petugas,bukti,urut from bank.jurnal
  union all
  select b.referensi,(b.diterima at time zone 'Asia/Jakarta')::date,null,'Pembayaran pengepul',0,b.nominal_rp,
    j.pembeli,'Penjualan',p.nama,j.id::text,0 from bank.pembayaran b join bank.penjualan j on j.id=b.penjualan_id
    join bank.profil p on p.akun_id=b.pembuat_id;
revoke all on bank.buku_rw from public, anon, authenticated;
create function bank.periode_terbuka(hari date) returns void language plpgsql set search_path='' as $$
begin
  if hari is null or not isfinite(hari) or hari < date '1900-01-01' or hari>=date '2100-01-01' then
    raise sqlstate 'PT400' using message='Tanggal tidak valid.';
  end if;
  if exists(select from bank.tutup where bulan>=date_trunc('month',hari)::date) then
    raise sqlstate 'PT409' using message='Periode sudah ditutup. Catat penyesuaian di bulan terbuka.';
  end if;
end $$;
create function bank.cek_periode_pilot() returns trigger language plpgsql security definer set search_path='' as $$
declare nilai jsonb=to_jsonb(new);
begin
  perform pg_advisory_xact_lock(11023,1);
  perform bank.periode_terbuka((coalesce(nilai->>'diterima',nilai->>'diserahkan',nilai->>'waktu')::timestamptz at time zone 'Asia/Jakarta')::date);
  if tg_table_name='pembayaran' then
    if exists(select from bank.pembayaran where lower(btrim(referensi))=lower(btrim(new.referensi)))
      or exists(select from bank.jurnal where lower(ref)=lower(btrim(new.referensi))) then
      raise sqlstate 'PT409' using message='Referensi pembayaran sudah tercatat.';
    end if;
  end if;
  return new;
end $$;
create trigger periode_bayar before insert on bank.pembayaran for each row execute function bank.cek_periode_pilot();
create trigger periode_jual before insert on bank.penjualan for each row execute function bank.cek_periode_pilot();
create trigger periode_stok before insert on bank.mutasi_stok for each row execute function bank.cek_periode_pilot();

create function bank.gram(teks text) returns integer language plpgsql immutable set search_path='' as $$
begin
  if coalesce(teks,'') !~ '^[0-9]{1,5}([.,][0-9]{1,3})?$' or replace(teks,',','.')::numeric<=0 then
    raise sqlstate 'PT400' using message='Isi kg positif, maksimal 3 desimal tanpa pemisah ribuan.';
  end if;
  return (replace(teks,',','.')::numeric*1000)::integer;
end $$;
create function bank.rupiah_rw(teks text) returns bigint language plpgsql immutable set search_path='' as $$
begin
  if coalesce(teks,'') !~ '^[1-9][0-9]{0,12}$' then raise sqlstate 'PT400' using message='Gunakan rupiah utuh positif tanpa pemisah.'; end if;
  return teks::bigint;
end $$;
create function bank.wajib(teks text) returns text language plpgsql immutable set search_path='' as $$
begin
  if coalesce(length(btrim(teks)),0) not between 1 and 180 then raise sqlstate 'PT400' using message='Lengkapi isian wajib (maksimal 180 karakter).'; end if;
  return btrim(teks);
end $$;
create function bank.periksa_baris(items jsonb,hari date,arsip boolean) returns jsonb language plpgsql set search_path='' as $$
#variable_conflict use_variable
declare b jsonb; hasil jsonb='[]'; nama text; harga bigint; g integer; tambahan jsonb; material uuid;
begin
  if jsonb_typeof(items) is distinct from 'array' or jsonb_array_length(items) not between 1 and 100 then
    raise sqlstate 'PT400' using message='Masukkan 1–100 baris material.';
  end if;
  for b in select value from jsonb_array_elements(items) loop
    nama=bank.wajib(b->>'jenis'); g=bank.gram(b->>'kg');
    if arsip then
      harga=bank.rupiah_rw(b->>'harga');
      tambahan=jsonb_build_object('tertulis',bank.rupiah_rw(b->>'tertulis'),'baku',nullif(btrim(b->>'baku'),''),'ragu',coalesce((b->>'ragu')::boolean,false));
    else
      select m.id,t.harga into material,harga from bank.material m join bank.tarif t on t.jenis=m.id
        where m.nama=nama and m.aktif and m.satuan='kg' and t.mulai<=hari and scale(trim_scale(g/1000.0))<=m.presisi
        order by t.mulai desc limit 1;
      if harga is null or harga is distinct from (b->>'harga')::bigint then
        raise sqlstate 'PT409' using message='Periksa tarif dan presisi berat pada tanggal setor. Muat ulang jika tarif berubah.';
      end if;
      if exists(select from jsonb_array_elements(hasil) a where a->>'jenis'=nama) then
        raise sqlstate 'PT400' using message='Gabungkan berat untuk jenis yang sama.';
      end if;
      tambahan=jsonb_build_object('id',material);
    end if;
    if harga>10000000 or round(g*harga/1000.0)<1 then raise sqlstate 'PT400' using message='Harga atau nilai baris di luar batas.'; end if;
    hasil=hasil||jsonb_build_array(tambahan||jsonb_build_object('jenis',nama,'gram',g,'harga',harga,'nilai',round(g*harga/1000.0)));
  end loop;
  return hasil;
end $$;
create function bank.ubah_rw(aksi text, data jsonb, kunci uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
#variable_conflict use_variable
declare
  p bank.profil; hasil jsonb; hari date=(data->>'tanggal')::date; kode text=btrim(data->>'kode');
  no_anggota text=data->>'nasabah'; wilayah text; petugas_rt text; baris jsonb; b jsonb; item record;
  bukti bank.titipan; paket bank.kiriman; kantong bank.kantong; nilai bigint; saldo bigint; uang bigint;
  alasan text=nullif(btrim(data->>'alasan'),''); status_baru text=data->>'status'; material uuid; id_jadwal uuid;
  loket uuid; total integer; ref text=btrim(data->>'ref'); jenis text; catatan text; id_jual uuid;
begin
  p=bank.izin('warga','rt','rw','bendahara');
  hasil=bank.mulai_permintaan(kunci,'rw/'||aksi,data);
  if hasil is not null then return hasil; end if;
  perform set_config('bank.alasan',coalesce(alasan,aksi),true);
  select r.nomor into petugas_rt from bank.tugas_rt t join bank.rt r on r.id=t.wilayah where t.akun=p.akun_id;
  if p.peran='rt' and petugas_rt is null then raise sqlstate 'PT403' using message='Wilayah tugas belum diatur.'; end if;
  if aksi not in ('arsip','nama_arsip','tautkan','aduan','jawab') then perform bank.periode_terbuka(hari); end if;

  if aksi='arsip' then
    perform bank.izin('rw');
    if (data->>'setuju') is distinct from 'true' or hari is null or not isfinite(hari) then raise sqlstate 'PT400' using message='Periksa dan setujui lembar dahulu.'; end if;
    baris=bank.periksa_baris(data->'baris',hari,true);
    catatan=bank.wajib(data->>'sumber');
    if exists(select from bank.arsip a where a.kode=kode or (a.tanggal=hari and lower(a.sumber)=lower(catatan))) then
      raise sqlstate 'PT409' using message='Dokumen sudah ada. Arsip asli tetap utuh.';
    end if;
    insert into bank.arsip(kode,tanggal,sumber,tertulis,baris,pemeriksa)
      values(kode,hari,catatan,bank.rupiah_rw(data->>'tertulis'),baris,p.akun_id);
  elsif aksi='nama_arsip' then
    perform bank.izin('rw');
    if not exists(select from bank.arsip a where a.kode=kode and (data->>'posisi')::int between 1 and jsonb_array_length(a.baris)) then
      raise sqlstate 'PT400' using message='Baris arsip tidak tersedia.';
    end if;
    insert into bank.nama_arsip values(kode,(data->>'posisi')::smallint,bank.wajib(data->>'baku'),bank.wajib(alasan))
      on conflict(arsip,posisi) do update set baku=excluded.baku,alasan=excluded.alasan;
  elsif aksi='tautkan' then
    perform bank.izin('rw');
    if not exists(select from bank.titipan t where t.kode=data->>'bukti' and t.sah is not null) then
      raise sqlstate 'PT400' using message='Pilih bukti sah untuk pencocokan.';
    end if;
    insert into bank.tautan_arsip values(kode,data->>'bukti');
  elsif aksi='aduan' then
    perform bank.izin('warga');
    if not exists(select from bank.titipan t join bank.anggota a on a.nomor=t.nasabah
      where a.id=p.anggota_id and t.kode=kode and t.status<>'Draf') then raise sqlstate 'PT403' using message='Bukti tidak tersedia.'; end if;
    insert into bank.aduan(bukti,alasan) values(kode,bank.wajib(alasan));
  elsif aksi='jawab' then
    perform bank.izin('rw');
    update bank.aduan set keputusan=bank.wajib(alasan) where id=(data->>'id')::bigint and keputusan is null;
    if not found then raise sqlstate 'PT409' using message='Laporan sudah ditanggapi.'; end if;
  elsif aksi in ('setor','kantong') then
    perform bank.izin('rt');
    if no_anggota is not null or aksi='setor' then
      select r.nomor into wilayah from bank.keanggotaan h join bank.rt r on r.id=h.wilayah
        join bank.anggota a on a.id=h.anggota where a.nomor=no_anggota and h.mulai<=hari
        and h.status='Aktif' and h.mulai=(select max(h2.mulai) from bank.keanggotaan h2 where h2.anggota=a.id and h2.mulai<=hari);
      if wilayah is distinct from petugas_rt then raise sqlstate 'PT403' using message='Nasabah tidak aktif di RT ini pada tanggal tersebut.'; end if;
    end if;
    if aksi='kantong' then
      if not exists(select from bank.material m where m.nama=data->>'jenis' and m.aktif and m.satuan='kg') then raise sqlstate 'PT400' using message='Jenis tidak tersedia.'; end if;
      insert into bank.kantong values(bank.wajib(kode),bank.wajib(data->>'titik'),bank.wajib(data->>'lokasi'),petugas_rt,hari,
        (data->>'jam')::time,p.nama,data->>'jenis',bank.gram(data->>'kg'),no_anggota,null);
    else
      baris=bank.periksa_baris(data->'baris',hari,false);
      if data->>'kantong' is not null then
        select * into kantong from bank.kantong q where q.kode=data->>'kantong' and q.rt=petugas_rt and q.bukti is null
          and q.tanggal<=hari and (q.nasabah is null or q.nasabah=no_anggota) for update;
        if not found or jsonb_array_length(baris)<>1 or kantong.jenis<>baris->0->>'jenis' or kantong.gram<>(baris->0->>'gram')::int then
          raise sqlstate 'PT409' using message='Pemilik, tanggal, jenis atau berat tidak cocok dengan kantong.';
        end if;
      end if;
      total=nextval('bank.no_layanan');
      kode='S-'||lpad(total::text,greatest(3,length(total::text)),'0');
      insert into bank.titipan(kode,nasabah,rt,tanggal,sumber,petugas,baris,status)
        values(kode,no_anggota,wilayah,hari,case when kantong.kode is null then bank.wajib(data->>'sumber') else 'Drop box '||kantong.kode end,
        p.nama,baris,case when status_baru='Draf' then 'Draf' else 'Menunggu Verifikasi' end);
      update bank.kantong q set bukti=kode,nasabah=no_anggota where q.kode=kantong.kode;
    end if;
  elsif aksi in ('ajukan','batal','perbaiki') then
    perform bank.izin('rt');
    select * into bukti from bank.titipan t where t.kode=kode and t.rt=petugas_rt and t.kiriman is null
      and t.status in ('Draf','Menunggu Verifikasi','Perlu Koreksi') for update;
    if not found or hari<bukti.tanggal then raise sqlstate 'PT409' using message='Periksa tanggal dan status bukti.'; end if;
    perform bank.periode_terbuka(bukti.tanggal);
    if aksi='batal' then
      perform bank.wajib(alasan);
      update bank.titipan t set status='Dibatalkan',batal=hari where t.kode=kode;
      update bank.kantong q set bukti=null where q.bukti=kode;
    else
      if aksi='perbaiki' then
        perform bank.wajib(alasan);
        if exists(select from bank.kantong q where q.bukti=kode) then raise sqlstate 'PT409' using message='Periksa kembali kantong sebelum pengajuan.'; end if;
        baris=bank.periksa_baris(data->'baris',bukti.tanggal,false);
      elsif bukti.status<>'Draf' then raise sqlstate 'PT409' using message='Bukti bukan draf.'; end if;
      update bank.titipan t set status='Menunggu Verifikasi',baris=coalesce(baris,bukti.baris) where t.kode=kode;
    end if;
  elsif aksi='kirim' then
    perform bank.izin('rt');
    total=jsonb_array_length(data->'bukti');
    if coalesce(total,0)=0 or total<>(select count(*) from bank.titipan t where t.rt=petugas_rt and t.tanggal<=hari
      and t.kiriman is null and t.status='Menunggu Verifikasi' and data->'bukti' ? t.kode) then
      raise sqlstate 'PT409' using message='Pilih bukti RT sendiri yang belum dikirim. Periksa juga tanggal kirim.';
    end if;
    kode='KRM-'||nextval('bank.no_kiriman');
    select jsonb_object_agg(x.nama,x.g) into baris from (
      select v->>'jenis' nama,sum((v->>'gram')::bigint) g from bank.titipan t cross join lateral jsonb_array_elements(t.baris) v
        where data->'bukti' ? t.kode and t.rt=petugas_rt group by 1) x;
    insert into bank.kiriman(kode,rt,tanggal,pengirim,kirim) values(kode,petugas_rt,hari,p.nama,baris);
    update bank.titipan t set kiriman=kode where data->'bukti' ? t.kode and t.rt=petugas_rt;
  elsif aksi in ('periksa','kembali') then
    perform bank.izin('rw');
    select * into paket from bank.kiriman k where k.kode=kode and k.status in ('Dikirim','Selisih') for update;
    if not found or hari<greatest(paket.tanggal,paket.diperiksa) then raise sqlstate 'PT409' using message='Kiriman sudah selesai atau tanggal periksa tidak sesuai.'; end if;
    if aksi='kembali' then
      perform bank.wajib(alasan);
      if not exists(select from bank.titipan t where t.kiriman=kode and t.kode=data->>'bukti') then raise sqlstate 'PT400' using message='Pilih bukti yang perlu diperbaiki.'; end if;
      update bank.titipan t set kiriman=null,status=case when t.kode=data->>'bukti' then 'Perlu Koreksi' else 'Menunggu Verifikasi' end where t.kiriman=kode;
      update bank.kiriman k set status='Dikembalikan',alasan=alasan,diperiksa=hari,penerima=p.nama where k.kode=kode;
    else
      select jsonb_object_agg(key,bank.gram(value)) into baris from jsonb_each_text(data->'terima');
      if baris is null or (select array_agg(key order by key) from jsonb_object_keys(baris) key)
        is distinct from (select array_agg(key order by key) from jsonb_object_keys(paket.kirim) key)
        then raise sqlstate 'PT400' using message='Lengkapi semua hasil timbang.'; end if;
      if baris<>paket.kirim or paket.status='Selisih' then perform bank.wajib(alasan); end if;
      status_baru=case when baris=paket.kirim then 'Disahkan' else 'Selisih' end;
      update bank.kiriman k set status=status_baru,terima=baris,diperiksa=hari,penerima=p.nama,alasan=alasan where k.kode=kode;
      if status_baru='Disahkan' then
        insert into bank.sesi_timbang(lokasi,mulai,selesai) values('Serah terima '||kode,hari::timestamp at time zone 'Asia/Jakarta',
          (hari+1)::timestamp at time zone 'Asia/Jakarta') returning id into loket;
        for bukti in select * from bank.titipan t where t.kiriman=kode and t.sah is null loop
          -- Proyeksikan satu bukti sah ke riwayat lama agar aplikasi Flutter juga dapat membacanya.
          insert into bank.setoran(nomor_bukti,sesi_id,anggota_id,rt_asal_id,kolektif,petugas_id,waktu)
            select bukti.kode,loket,a.id,r.id,false,p.akun_id,hari::timestamp at time zone 'Asia/Jakarta'
            from bank.anggota a,bank.rt r where a.nomor=bukti.nasabah and r.nomor=bukti.rt returning id into id_jual;
          nilai=0;
          for b in select value from jsonb_array_elements(bukti.baris) loop
            nilai=nilai+(b->>'nilai')::bigint;
            insert into bank.detail_setoran(setoran_id,material_id,jumlah,satuan)
              values(id_jual,(b->>'id')::uuid,(b->>'gram')::numeric/1000,'kg');
            insert into bank.mutasi_stok(material_id,satuan,delta,waktu,jenis,sumber_id,pencatat_id)
              values((b->>'id')::uuid,'kg',(b->>'gram')::numeric/1000,hari::timestamp at time zone 'Asia/Jakarta','setoran',id_jual,p.akun_id);
          end loop;
          insert into bank.jurnal(ref,tanggal,nasabah,kategori,tabungan,keterangan,sumber,petugas,bukti)
            values(bukti.kode,hari,bukti.nasabah,'Setoran',nilai,kode,bukti.sumber,p.nama,bukti.kode);
          update bank.titipan t set status='Disahkan',sah=hari where t.kode=bukti.kode;
        end loop;
      end if;
    end if;
  elsif aksi in ('tarik','biaya','koreksi','awal','kas_awal') then
    if aksi in ('koreksi','awal','kas_awal') then perform bank.izin('rw'); else perform bank.izin('bendahara'); end if;
    nilai=bank.rupiah_rw(data->>'nilai'); ref=bank.wajib(ref);
    if exists(select from bank.buku_rw u where lower(u.ref)=lower(ref)) or ref ~* '^S-' then
      raise sqlstate 'PT409' using message='Referensi sudah digunakan atau dikhususkan untuk setoran.';
    end if;
    jenis=case aksi when 'tarik' then 'Penarikan' when 'biaya' then 'Biaya' when 'koreksi' then 'Koreksi' when 'awal' then 'Saldo awal' else 'Kas awal' end;
    if aksi='koreksi' then
      select * into bukti from bank.titipan t where t.kode=data->>'bukti' and t.sah<=hari;
      if not found or (data->>'arah') not in ('Tambah','Kurang') or data->>'arah' is null then raise sqlstate 'PT400' using message='Periksa arah dan bukti koreksi.'; end if;
      no_anggota=bukti.nasabah;
      if data->>'arah'='Kurang' then nilai=-nilai; end if;
    end if;
    if aksi in ('biaya','kas_awal') then no_anggota=null; else perform bank.wajib(no_anggota); end if;
    if aksi in ('tarik','biaya') then nilai=-nilai; end if;
    select coalesce(sum(j.tabungan),0) into saldo from bank.jurnal j where j.nasabah=no_anggota and j.tanggal<=hari;
    select coalesce(sum(j.kas),0) into uang from bank.buku_rw j where j.tanggal<=hari;
    if aksi in ('tarik','koreksi') and (saldo+nilai<0 or exists(select from (
      select j.tanggal,sum(sum(j.tabungan)) over(order by j.tanggal) s from bank.jurnal j where j.nasabah=no_anggota group by j.tanggal
    ) x where x.tanggal>hari and x.s+nilai<0)) then raise sqlstate 'PT409' using message='Saldo tersedia tidak cukup.'; end if;
    if aksi in ('tarik','biaya') and (uang+nilai<0 or exists(select from (
      select j.tanggal,sum(sum(j.kas)) over(order by j.tanggal) s from bank.buku_rw j group by j.tanggal
    ) x where x.tanggal>hari and x.s+nilai<0)) then raise sqlstate 'PT409' using message='Kas tidak cukup.'; end if;
    if aksi in ('tarik','biaya') and data->>'dibayar' is distinct from 'true' then raise sqlstate 'PT400' using message='Konfirmasi hanya setelah pembayaran berhasil.'; end if;
    insert into bank.jurnal(ref,tanggal,nasabah,kategori,tabungan,kas,keterangan,sumber,petugas,bukti)
      values(ref,hari,no_anggota,jenis,case when no_anggota is null then 0 else nilai end,
        case when aksi in ('tarik','biaya','kas_awal') then nilai else 0 end,bank.wajib(alasan),bank.wajib(data->>'sumber'),p.nama,bukti.kode);
  elsif aksi='tarif' then
    perform bank.izin('rw');
    select m.id into material from bank.material m where m.nama=data->>'jenis' and m.aktif and m.satuan='kg';
    if material is null then
      insert into bank.material(nama,satuan,presisi) values(bank.wajib(data->>'jenis'),'kg',3) returning id into material;
    end if;
    insert into bank.tarif values(material,hari,bank.rupiah_rw(data->>'harga'),coalesce((data->>'umum')::boolean,false));
  elsif aksi='anggota' then
    perform bank.izin('rw');
    perform bank.wajib(alasan);
    select a.id into material from bank.anggota a where a.nomor=no_anggota;
    if not found then
      insert into bank.anggota(nomor,nama,rt_id) values(bank.wajib(no_anggota),bank.wajib(data->>'nama'),(select id from bank.rt where nomor=data->>'rt')) returning id into material;
    end if;
    if exists(select from bank.keanggotaan h where h.anggota=material and h.mulai>=hari)
      or exists(select from bank.titipan t where t.nasabah=no_anggota and t.tanggal>=hari) then
      raise sqlstate 'PT409' using message='Tanggal efektif harus setelah riwayat yang sudah tercatat.';
    end if;
    if status_baru='Ditutup' and (exists(select from bank.titipan t where t.nasabah=no_anggota and t.status not in ('Dibatalkan','Disahkan'))
      or (select coalesce(sum(j.tabungan),0) from bank.jurnal j where j.nasabah=no_anggota)<>0) then
      raise sqlstate 'PT409' using message='Selesaikan saldo dan bukti tertunda sebelum penutupan.';
    end if;
    insert into bank.keanggotaan values(material,hari,(select id from bank.rt where nomor=data->>'rt'),status_baru,alasan);
  elsif aksi='jadwal' then
    perform bank.izin('rw');
    id_jadwal=coalesce((data->>'id')::uuid,gen_random_uuid());
    insert into bank.jadwal(id,mulai,lokasi,status) values(id_jadwal,(hari+(data->>'jam')::time) at time zone 'Asia/Jakarta',bank.wajib(data->>'lokasi'),status_baru)
      on conflict(id) do update set mulai=excluded.mulai,lokasi=excluded.lokasi,status=excluded.status;
    insert into bank.jadwal_rt values(id_jadwal,data->>'rt',bank.wajib(data->>'penanggung'),alasan)
      on conflict(id) do update set rt=excluded.rt,penanggung=excluded.penanggung,catatan=excluded.catatan;
  elsif aksi='tutup' then
    perform bank.izin('rw');
    if exists(select from bank.kiriman k where k.tanggal<date_trunc('month',hari)+interval '1 month' and k.status='Selisih') then
      raise sqlstate 'PT409' using message='Selesaikan selisih timbang sebelum tutup bulan.';
    end if;
    insert into bank.tutup values(date_trunc('month',hari)::date,p.akun_id);
  else raise sqlstate 'PT400' using message='Tindakan tidak tersedia.';
  end if;
  return bank.akhiri_permintaan(kunci,'rw/'||aksi,data,jsonb_build_object('kode',coalesce(kode,ref),'status',status_baru));
exception
  when unique_violation then raise sqlstate 'PT409' using message='Catatan ini sudah ada. Periksa kode atau tanggal berlaku.';
  when check_violation or foreign_key_violation or not_null_violation or data_exception then raise sqlstate 'PT400' using message='Periksa tanggal, angka dan referensi isian.';
end $$;
create function bank.baca_rw() returns jsonb language plpgsql stable security definer set search_path='' as $$
#variable_conflict use_variable
declare p bank.profil; wilayah text; saya text; rw boolean; rt boolean; keuangan boolean; hasil jsonb;
begin
  p=bank.izin('rw','rt','warga','bendahara');
  rw=p.peran='rw'; rt=p.peran='rt'; keuangan=rw or p.peran='bendahara';
  select r.nomor into wilayah from bank.tugas_rt t join bank.rt r on r.id=t.wilayah where t.akun=p.akun_id;
  select a.nomor into saya from bank.anggota a where a.id=p.anggota_id;
  if rt and wilayah is null then raise sqlstate 'PT403' using message='Wilayah tugas belum diatur.'; end if;
  hasil=jsonb_build_object('peran',p.peran,'nama',p.nama,'rt',wilayah,'saya',saya,
    'wilayah',(select jsonb_agg(nomor order by nomor) from bank.rt where rw or nomor=wilayah),
    'anggota',(select jsonb_agg(to_jsonb(q) order by q.nasabah,q.mulai) from (
      select a.nomor nasabah,a.nama,r.nomor rt,h.mulai,h.status,
        lead(h.mulai) over(partition by a.id order by h.mulai)-1 selesai
      from bank.keanggotaan h join bank.anggota a on a.id=h.anggota join bank.rt r on r.id=h.wilayah
    ) q where keuangan or (rt and q.rt=wilayah) or q.nasabah=saya),
    'jadwal',(select jsonb_agg(jsonb_build_object('id',j.id,'rt',l.rt,'lokasi',j.lokasi,'status',j.status,
      'tanggal',(j.mulai at time zone 'Asia/Jakarta')::date,'jam',to_char(j.mulai at time zone 'Asia/Jakarta','HH24:MI'),
      'penanggung',l.penanggung,'catatan',l.catatan) order by j.mulai)
      from bank.jadwal j join bank.jadwal_rt l on l.id=j.id where rw or (j.status<>'draf' and (not rt or l.rt=wilayah))),
    'bukti',(select jsonb_agg(to_jsonb(t) order by t.tanggal desc,t.kode desc) from bank.titipan t
      where rw or (rt and t.rt=wilayah) or (t.nasabah=saya and t.status<>'Draf')),
    'aduan',(select jsonb_agg(to_jsonb(a) order by a.id desc) from bank.aduan a join bank.titipan t on t.kode=a.bukti
      where rw or t.nasabah=saya or (rt and t.rt=wilayah)),
    'jurnal',(select jsonb_agg(to_jsonb(j) order by j.tanggal,j.urut,j.ref) from bank.buku_rw j
      where keuangan or j.nasabah=saya));
  if rt or rw then
    hasil=hasil||jsonb_build_object(
      'tarif',(select jsonb_agg(jsonb_build_object('jenis',m.nama,'mulai',t.mulai,'harga',t.harga,'umum',t.umum)
        order by t.mulai desc,m.nama) from bank.tarif t join bank.material m on m.id=t.jenis where m.aktif),
      'kiriman',(select jsonb_agg(to_jsonb(k) order by k.tanggal desc,k.kode desc) from bank.kiriman k where rw or k.rt=wilayah),
      'kantong',(select jsonb_agg(to_jsonb(k) order by k.tanggal desc) from bank.kantong k where rw or k.rt=wilayah));
  end if;
  if keuangan then
    hasil=hasil||jsonb_build_object(
      'stok',(select jsonb_agg(jsonb_build_object('jenis',m.nama,'id',m.id,'tanggal',(s.waktu at time zone 'Asia/Jakarta')::date,
        'gram',s.delta*1000,'asal',s.jenis,'ref',s.sumber_id) order by s.waktu)
        from bank.mutasi_stok s join bank.material m on m.id=s.material_id where s.satuan='kg'),
      'jual',(select jsonb_agg(bank.tagihan(j.id) order by j.diserahkan desc) from bank.penjualan j));
  end if;
  if rw then
    hasil=hasil||jsonb_build_object(
      'arsip',(select jsonb_agg(to_jsonb(a)||jsonb_build_object('pemeriksa',u.nama,
        'baris',(select jsonb_agg(case when n.baku is null then e.b else e.b||jsonb_build_object('baku',n.baku,'ragu',false) end order by e.i)
          from jsonb_array_elements(a.baris) with ordinality as e(b,i)
          left join bank.nama_arsip n on n.arsip=a.kode and n.posisi=e.i),
        'tautan',
        (select jsonb_agg(l.bukti) from bank.tautan_arsip l where l.arsip=a.kode)) order by a.tanggal desc,a.kode)
        from bank.arsip a join bank.profil u on u.akun_id=a.pemeriksa),
      'tutup',(select jsonb_agg(bulan order by bulan desc) from bank.tutup),
      'log',(select jsonb_agg(to_jsonb(v) order by v.id desc) from (select * from bank.jejak order by id desc limit 500) v),
      'statistik',(select jsonb_agg(to_jsonb(s)) from (select tanggal,halaman,sesi,perangkat,count(*) jumlah from bank.kunjungan group by 1,2,3,4) s));
  end if;
  return jsonb_strip_nulls(hasil);
end $$;

create function bank.publik_rw() returns jsonb language sql stable security definer set search_path='' as $$
  select jsonb_build_object('harga',(select jsonb_agg(jsonb_build_object('jenis',m.nama,'harga',t.harga,'mulai',t.mulai) order by m.nama)
    from bank.material m join lateral (select * from bank.tarif v where v.jenis=m.id and v.mulai<=(now() at time zone 'Asia/Jakarta')::date
      order by v.mulai desc limit 1) t on t.umum where m.aktif),
    'jadwal',(select jsonb_agg(jsonb_build_object('rt',l.rt,'mulai',j.mulai,'lokasi',j.lokasi,'status',j.status) order by j.mulai)
      from bank.jadwal_rt l join bank.jadwal j on j.id=l.id where j.status in ('terjadwal','ditunda') and j.mulai>=now()))
$$;
create function bank.kunjung_rw(halaman text,sesi uuid,perangkat uuid) returns void language plpgsql security definer set search_path='' as $$
begin
  if halaman in ('Beranda','Jadwal','Material','Laporan','Berita','Panduan') then
    insert into bank.kunjungan(halaman,sesi,perangkat) values(halaman,sesi,perangkat);
  end if;
end $$;

-- Akses tabel tetap tertutup. Hanya fungsi layanan berikut yang diekspos.
create function public.baca_rw() returns jsonb language sql security invoker set search_path='' as $$select bank.baca_rw()$$;
create function public.ubah_rw(aksi text,data jsonb,kunci uuid) returns jsonb language sql security invoker set search_path='' as $$select bank.ubah_rw(aksi,data,kunci)$$;
create function public.publik_rw() returns jsonb language sql security invoker set search_path='' as $$select bank.publik_rw()$$;
create function public.kunjung_rw(halaman text,sesi uuid,perangkat uuid) returns void language sql security invoker set search_path='' as $$select bank.kunjung_rw(halaman,sesi,perangkat)$$;
revoke all on function bank.audit_rw(),bank.cek_periode_pilot(),bank.periode_terbuka(date),bank.gram(text),bank.rupiah_rw(text),bank.wajib(text),
  bank.periksa_baris(jsonb,date,boolean),bank.baca_rw(),bank.ubah_rw(text,jsonb,uuid),public.baca_rw(),public.ubah_rw(text,jsonb,uuid),
  bank.publik_rw(),bank.kunjung_rw(text,uuid,uuid),public.publik_rw(),public.kunjung_rw(text,uuid,uuid) from public,anon,authenticated;
grant execute on function bank.baca_rw(),bank.ubah_rw(text,jsonb,uuid),public.baca_rw(),public.ubah_rw(text,jsonb,uuid) to authenticated;
grant execute on function bank.publik_rw(),bank.kunjung_rw(text,uuid,uuid),public.publik_rw(),public.kunjung_rw(text,uuid,uuid) to anon,authenticated;
