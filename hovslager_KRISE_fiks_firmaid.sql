-- KRISE-FIKS: koble innlogget bruker/profil til firmaet der dataene faktisk ligger.
-- Kjor i Supabase SQL Editor mens du er logget inn som prosjekt-eier.
-- Endrer kun hov_firma.auth_user_id og hov_profiles for firma_id under.

begin;

-- 1) Kontroller at dataene finnes pa riktig firma
select 'hov_priser' as tabell, count(*) as rader
from public.hov_priser
where firma_id = '441fee94-6af6-4090-ba27-dceed27d5a9a'
union all
select 'hov_jobber', count(*)
from public.hov_jobber
where firma_id = '441fee94-6af6-4090-ba27-dceed27d5a9a'
union all
select 'hov_kunder', count(*)
from public.hov_kunder
where firma_id = '441fee94-6af6-4090-ba27-dceed27d5a9a';

-- 2) Finn bruker-ID for e-posten du logger inn med.
-- Bytt e-post hvis du logger inn med en annen bruker.
with u as (
  select id, email
  from auth.users
  where lower(email) = lower('greknuts@online.no')
  limit 1
)
select 'BRUKER SOM BLIR KOBLET' as info, * from u;

-- 3) Koble firmaet med data til denne auth-brukeren.
with u as (
  select id, email
  from auth.users
  where lower(email) = lower('greknuts@online.no')
  limit 1
)
update public.hov_firma f
set auth_user_id = u.id,
    epost = coalesce(f.epost, u.email)
from u
where f.id = '441fee94-6af6-4090-ba27-dceed27d5a9a'
returning f.id, f.navn, f.epost, f.auth_user_id;

-- 4) Opprett/oppdater profil slik RLS og frontend peker til riktig firma.
with u as (
  select id, email
  from auth.users
  where lower(email) = lower('greknuts@online.no')
  limit 1
)
insert into public.hov_profiles (auth_user_id, firma_id, rolle, epost)
select u.id, '441fee94-6af6-4090-ba27-dceed27d5a9a'::uuid, 'hovslager', u.email
from u
on conflict (auth_user_id)
do update set
  firma_id = excluded.firma_id,
  rolle = case when public.hov_profiles.rolle = 'sysadm' then 'sysadm' else excluded.rolle end,
  epost = excluded.epost
returning auth_user_id, firma_id, rolle, epost;

-- 5) Kontroller sluttstatus
select f.id as firma_id, f.navn, f.epost, f.auth_user_id, p.rolle, p.auth_user_id as profile_auth_user_id
from public.hov_firma f
left join public.hov_profiles p on p.firma_id = f.id
where f.id = '441fee94-6af6-4090-ba27-dceed27d5a9a';

commit;
