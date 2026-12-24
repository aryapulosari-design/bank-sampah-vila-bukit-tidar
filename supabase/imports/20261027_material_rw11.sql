-- Rekap RW XI 27 Oktober 2026. Tinjau di Katalog sebelum mengaktifkan.
-- Pertahankan material yang sudah terdaftar, termasuk status dan presisinya.
insert into bank.material (nama, satuan, presisi, aktif)
select jenis, 'kg', 3, false
from (values
  ('Duplek'), ('Kardus'), ('HVS'),
  ('Botol / Bodong'), -- ejaan perlu konfirmasi pengurus
  ('Aqua Gelas'), ('Bak Campur'), ('Jerigen'), ('Omplong'),
  ('Tutup Botol'), ('Botol Kaca'), ('Mainan')
) as rekap(jenis)
where not exists (
  select 1 from bank.material m where lower(btrim(m.nama)) = lower(rekap.jenis)
)
on conflict (nama) do nothing;
