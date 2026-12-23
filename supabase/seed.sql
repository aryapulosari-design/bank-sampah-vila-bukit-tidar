
-- Run only against local or staging projects with synthetic data.
insert into bank.rt(id,nomor) values
 ('c1100000-0000-0000-0000-000000000010','10'),
 ('c1100000-0000-0000-0000-000000000012','12')
on conflict (id) do nothing;
insert into bank.anggota(id,nomor,nama,rt_id) values
 ('c1110000-0000-0000-0000-000000000001','KL-001','Ani Rahma','c1100000-0000-0000-0000-000000000010'),
 ('c1110000-0000-0000-0000-000000000002','KL-002','Ani Rahma','c1100000-0000-0000-0000-000000000012'),
 ('c1110000-0000-0000-0000-000000000012','KL-012','Budi Santoso','c1100000-0000-0000-0000-000000000010')
on conflict (id) do nothing;
-- Riwayat awal hanya untuk akun sintetis yang belum memiliki riwayat.
insert into bank.keanggotaan(anggota,mulai,wilayah,status,alasan)
select a.id,'2026-12-01',a.rt_id,'Aktif','Pembukaan akun latihan'
from bank.anggota a where a.id in ('c1110000-0000-0000-0000-000000000001',
  'c1110000-0000-0000-0000-000000000002','c1110000-0000-0000-0000-000000000012')
  and not exists(select from bank.keanggotaan k where k.anggota=a.id);
insert into bank.material(id,nama,satuan,presisi) values
 ('c1120000-0000-0000-0000-000000000001','Botol PET','kg',3),
 ('c1120000-0000-0000-0000-000000000002','Kardus','kg',3),
 ('c1120000-0000-0000-0000-000000000003','Minyak jelantah','liter',2),
 ('c1120000-0000-0000-0000-000000000004','Kertas campur','kg',3),
 ('c1120000-0000-0000-0000-000000000005','Kaleng aluminium','kg',3)
on conflict (id) do nothing;
insert into bank.sesi_timbang(id,lokasi,mulai,selesai) values
 ('c1130000-0000-0000-0000-000000000001','Depo Vila Bukit Tidar',now()-interval '1 hour',now()+interval '7 days')
on conflict (id) do nothing;
insert into bank.jadwal(id,mulai,lokasi,kontak_resmi,status) values
 ('c1140000-0000-0000-0000-000000000001',
  (date_trunc('day',now() at time zone 'Asia/Jakarta')+interval '6 days 8 hours') at time zone 'Asia/Jakarta',
  'Depo Vila Bukit Tidar','Sekretariat RW XI','terjadwal')
on conflict (id) do nothing;
insert into bank.berita(id,judul,url,tanggal,terbit) values
 ('c1150000-0000-0000-0000-000000000001','Kerja sama RW XI Merjosari dan Human Roots',
  'https://rw11merjosari.org/2026/01/23/rw-xi-merjosari-teken-mou-dengan-human-roots-wujudkan-kemandirian-ekonomi-dan-lingkungan-berkelanjutan/',
  '2026-01-23',true)
on conflict (id) do nothing;
