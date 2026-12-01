
-- In staging, create these four accounts first in Supabase Auth with unique test passwords.
-- This script links identities already verified by the staging operator.
begin;
do $$
begin
  if (select count(*) from auth.users where email in (
    'warga-a@example.test','warga-b@example.test','petugas@example.test','bendahara@example.test'
  )) <> 4 then
    raise exception 'Buat empat akun Auth staging sebelum menjalankan skrip ini.';
  end if;
end $$;
insert into bank.profil(akun_id,peran,anggota_id,nama)
select u.id, x.peran, x.anggota_id::uuid, x.nama
from auth.users u join (values
  ('warga-a@example.test','warga','c1110000-0000-0000-0000-000000000001','Ani Rahma'),
  ('warga-b@example.test','warga','c1110000-0000-0000-0000-000000000002','Ani Rahma'),
  ('petugas@example.test','petugas',null,'Dimas Pratama'),
  ('bendahara@example.test','bendahara',null,'Nanda Putri')
) x(email,peran,anggota_id,nama) on x.email=u.email
on conflict (akun_id) do nothing;
insert into bank.petugas_sesi(sesi_id,akun_id)
select 'c1130000-0000-0000-0000-000000000001',id from auth.users where email='petugas@example.test'
on conflict do nothing;
commit;
