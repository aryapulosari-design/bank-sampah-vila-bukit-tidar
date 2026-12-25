create or replace function bank.buku(halaman text, periode date, mulai integer) returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare pemanggil bank.profil; result jsonb;
begin
  pemanggil := bank.izin('petugas','bendahara');
  if mulai is null or mulai<0 then raise sqlstate 'PT400' using message='Halaman tidak valid.'; end if;
  if halaman='setoran' then
    select coalesce(jsonb_agg(bank.bukti_setoran(x.id) order by x.waktu desc,x.id),'[]'::jsonb) into result from (
      select s.id,s.waktu from bank.setoran s where
        (pemanggil.peran='bendahara' or exists(select 1 from bank.petugas_sesi ps where ps.sesi_id=s.sesi_id and ps.akun_id=pemanggil.akun_id))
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
        (select * from bank.jadwal j order by j.mulai desc,j.id offset buku.mulai limit 50) x);
    when 'berita' then
      return (select coalesce(jsonb_agg(to_jsonb(x) order by x.tanggal desc),'[]'::jsonb) from
        (select * from bank.berita order by tanggal desc,id offset mulai limit 50) x);
    else raise sqlstate 'PT400' using message='Bagian buku tidak tersedia.';
  end case;
end $$;
