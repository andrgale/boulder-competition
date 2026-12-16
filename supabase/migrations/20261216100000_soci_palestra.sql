-- =============================================================================
-- Soci della palestra (gym_administrator) nelle iscrizioni
--
--   - registrations.socio_palestra_id: id del socio nel progetto della
--     palestra, quando l'iscrizione nasce dalla scelta tra i soci; serve a non
--     iscrivere due volte lo stesso socio alla stessa gara
--   - permesso soci.palestra.read (ruolo admin): cercare i soci della palestra
--     dalla pagina Nuova iscrizione (Edge Function soci-palestra)
-- =============================================================================

alter table public.registrations
    add column if not exists socio_palestra_id uuid;

comment on column public.registrations.socio_palestra_id is
    'Id del socio in gym_administrator (soci_members.id) se l''iscrizione e'' stata '
    'creata scegliendo il socio dalla palestra; null altrimenti.';

create unique index if not exists registrations_competition_socio_palestra_uidx
    on public.registrations (competition_id, socio_palestra_id)
    where socio_palestra_id is not null;

insert into public.permissions (permission_code, activity) values
    ('soci.palestra.read', 'Ricerca dei soci della palestra nella Nuova iscrizione (dati riportati da gym_administrator)')
on conflict (permission_code) do update set activity = excluded.activity;

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
  from public.roles r
 cross join public.permissions p
 where r.code = 'admin'
   and p.permission_code = 'soci.palestra.read'
on conflict do nothing;
