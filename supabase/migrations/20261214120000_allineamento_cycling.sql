
-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 01_profili_menu.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- ALLINEAMENTO A CYCLING_ADMINISTRATION
-- Una sola migration con tutte le parti di sistema portate da cycling:
-- profili (foto, reset password), menu, notifiche, parametri, template
-- documenti (liberatoria), mail, campanella, cancellazione account, log.
-- Idempotente: si può rilanciare (if not exists / create or replace).
-- =============================================================================

-- ── profili ─────────────────────────────────────────────────────────────────
alter table public.profiles
    add column if not exists path_photo text,
    add column if not exists psw_first_time text,
    add column if not exists psw_reset_requested_at timestamptz,
    add column if not exists photo_crop jsonb;

comment on column public.profiles.path_photo is
    'Path della foto profilo nel bucket foto-profilo';
comment on column public.profiles.psw_first_time is
    'Password provvisoria del primo accesso (create-athlete-user / reset-athlete-password)';
comment on column public.profiles.psw_reset_requested_at is
    'Ultimo reset password (Password dimenticata) riuscito: limite di frequenza della Edge Function reset-athlete-password';
comment on column public.profiles.photo_crop is
    'Ritaglio avatar {x,y,w,h} in frazioni della foto (path_photo); NULL = centro';

create or replace function public."getCognomeNomeProfilo"("profileId" uuid)
returns text
language sql
stable
security definer
set search_path to ''
as $$
  select coalesce(
    (select p.cognome || ' ' || p.nome from public.profiles as p where p.id = "profileId"),
    'Profilo Utente non trovato'
  );
$$;

-- ── notifiche push anche dal browser (versione web dell'app atleti) ─────────
alter table public.user_devices
  drop constraint if exists user_devices_platform_check;
alter table public.user_devices
  add constraint user_devices_platform_check
  check (platform = any (array['android'::text, 'ios'::text, 'web'::text]));

-- ── permessi di sistema (ruolo admin) ───────────────────────────────────────
insert into public.permissions (permission_code, activity) values
    ('parametri.write',        'Gestione parametri (generali, documenti, mail)'),
    ('template.doc.write',     'Gestione template documenti (liberatorie)'),
    ('security.log.read',      'Consultazione log / trace delle operazioni'),
    ('notifiche.admin.read',   'Segnalazioni degli atleti dall''app (campanella del gestionale) e richieste di cancellazione'),
    ('notifiche.atleti.write', 'Invio notifiche push agli atleti selezionati (gestionale)')
on conflict (permission_code) do update set activity = excluded.activity;

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
  from public.roles r
 cross join public.permissions p
 where r.code = 'admin'
   and p.permission_code in ('parametri.write', 'template.doc.write',
       'security.log.read', 'notifiche.admin.read', 'notifiche.atleti.write')
on conflict do nothing;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 02_menus_mobile_amm.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- menus.mobile_amm: voce del menu a scomparsa "Amministrazione" dell'app
-- smartphone (athlete_home_page).
--   false -> la voce (se mobile = true) va nella griglia della home
--   true  -> la voce (se mobile = true) va nel menu a scomparsa
-- Chi vede la voce resta deciso da role_menus: assegnare queste voci solo ai
-- ruoli di amministratori / direttivo, non al ruolo athlete.
-- =============================================================================

alter table public.menus
    add column if not exists mobile_amm boolean not null default false;

comment on column public.menus.mobile_amm is
    'App smartphone: true = voce nel menu a scomparsa Amministrazione invece che nella griglia della home';

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 03_notifications.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- notifications / notifications_translation
-- Testi parametrizzati delle notifiche (push / in-app), sul modello di
-- menus / menu_translations:
--   notifications.codice    -> chiave usata dal codice (Flutter / edge function)
--   notifications.notifica  -> testo predefinito (fallback)
--   notifications_translation.notifiche -> testo tradotto per locale
-- =============================================================================

create table if not exists public.notifications (
    id          uuid        not null default gen_random_uuid(),
    codice      text        not null,
    notifica    text        not null,
    created_at  timestamptz not null default now(),

    constraint notifications_pkey primary key (id),
    constraint notifications_codice_uk unique (codice)
);

comment on table  public.notifications is 'Testi predefiniti delle notifiche, identificati da un codice';
comment on column public.notifications.codice is 'Chiave della notifica usata dal codice applicativo';
comment on column public.notifications.notifica is 'Testo predefinito (fallback se manca la traduzione)';

create table if not exists public.notifications_translation (
    id            uuid        not null default gen_random_uuid(),
    notifiche_id  uuid        not null,
    locale        varchar     not null,
    notifiche     text        not null,
    created_at    timestamptz not null default now(),

    constraint notifications_translation_pkey primary key (id),
    constraint notifications_translation_notifiche_fk
        foreign key (notifiche_id) references public.notifications (id)
        on update cascade on delete cascade,
    constraint notifications_translation_notifica_locale_uk
        unique (notifiche_id, locale)
);

comment on table  public.notifications_translation is 'Traduzioni dei testi delle notifiche';
comment on column public.notifications_translation.notifiche_id is 'Notifica (notifications.id)';
comment on column public.notifications_translation.locale is 'Codice lingua (it, en, ...)';
comment on column public.notifications_translation.notifiche is 'Testo tradotto della notifica';

-- ----------------------------------------------------------------------------
-- RLS: lettura per tutti gli autenticati (i testi servono a chi genera le
-- notifiche), scrittura solo admin come per menus.
-- ----------------------------------------------------------------------------
alter table public.notifications enable row level security;
alter table public.notifications_translation enable row level security;

drop policy if exists notifications_select_policy on public.notifications;
create policy notifications_select_policy on public.notifications
    for select to authenticated using (true);

drop policy if exists notifications_insert_policy on public.notifications;
create policy notifications_insert_policy on public.notifications
    for insert to authenticated with check (public.has_role('admin'::text));

drop policy if exists notifications_update_policy on public.notifications;
create policy notifications_update_policy on public.notifications
    for update to authenticated
    using (public.has_role('admin'::text))
    with check (public.has_role('admin'::text));

drop policy if exists notifications_delete_policy on public.notifications;
create policy notifications_delete_policy on public.notifications
    for delete to authenticated using (public.has_role('admin'::text));

drop policy if exists notifications_service on public.notifications;
create policy notifications_service on public.notifications
    for all to service_role using (true) with check (true);

drop policy if exists notifications_translation_select_policy on public.notifications_translation;
create policy notifications_translation_select_policy on public.notifications_translation
    for select to authenticated using (true);

drop policy if exists notifications_translation_insert_policy on public.notifications_translation;
create policy notifications_translation_insert_policy on public.notifications_translation
    for insert to authenticated with check (public.has_role('admin'::text));

drop policy if exists notifications_translation_update_policy on public.notifications_translation;
create policy notifications_translation_update_policy on public.notifications_translation
    for update to authenticated
    using (public.has_role('admin'::text))
    with check (public.has_role('admin'::text));

drop policy if exists notifications_translation_delete_policy on public.notifications_translation;
create policy notifications_translation_delete_policy on public.notifications_translation
    for delete to authenticated using (public.has_role('admin'::text));

drop policy if exists notifications_translation_service on public.notifications_translation;
create policy notifications_translation_service on public.notifications_translation
    for all to service_role using (true) with check (true);

grant select, insert, update, delete on table public.notifications to authenticated;
grant select, insert, update, delete on table public.notifications_translation to authenticated;
grant all on table public.notifications to service_role;
grant all on table public.notifications_translation to service_role;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 04_parametri_team.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- parametri_team: parametri generali della società (una sola riga).
-- In Boulder Competition: denominazione, mittente delle mail, logo,
-- informativa privacy (PDF) e tema predefinito dell'app.
-- =============================================================================

create table if not exists public.parametri_team (
    singleton     boolean     not null default true,
    denominazione text        not null default 'Boulder Competition',
    sender_name   text        not null default 'Boulder Competition',
    path_logo     text,
    path_privacy  text,
    tema          text        not null default 'light',
    constraint parametri_team_pkey primary key (singleton),
    constraint parametri_team_singleton_check check (singleton),
    constraint parametri_team_sender_name_check check (length(btrim(sender_name)) > 0),
    constraint parametri_team_tema_check check (tema in ('light', 'dark', 'system'))
);

-- se la tabella esisteva già (versioni precedenti) aggiunge le colonne
alter table public.parametri_team
    add column if not exists sender_name  text,
    add column if not exists path_logo    text,
    add column if not exists path_privacy text,
    add column if not exists tema         text not null default 'light';
update public.parametri_team
   set sender_name = denominazione
 where sender_name is null or btrim(sender_name) = '';

insert into public.parametri_team (singleton) values (true)
on conflict (singleton) do nothing;

comment on table public.parametri_team is 'Parametri generali della società (una sola riga, singleton = true)';
comment on column public.parametri_team.sender_name is 'Mittente delle mail (variabile SENDERNAME)';
comment on column public.parametri_team.path_logo is 'Path del logo nel bucket logo-team';
comment on column public.parametri_team.path_privacy is 'Path del PDF dell''informativa privacy nel bucket privacy';
comment on column public.parametri_team.tema is 'Tema predefinito dell''app: light, dark o system (ogni utente può cambiarlo per sé)';

alter table public.parametri_team enable row level security;

drop policy if exists parametri_team_select_policy on public.parametri_team;
create policy parametri_team_select_policy on public.parametri_team
    for select to authenticated using (true);

drop policy if exists parametri_team_update_policy on public.parametri_team;
create policy parametri_team_update_policy on public.parametri_team
    for update to authenticated
    using (public.has_permission('parametri.write'::text))
    with check (public.has_permission('parametri.write'::text));

drop policy if exists parametri_team_service on public.parametri_team;
create policy parametri_team_service on public.parametri_team
    for all to service_role using (true) with check (true);

grant select, update on table public.parametri_team to authenticated;
grant all on table public.parametri_team to service_role;

-- Tema anche prima del login (schermata di accesso).
create or replace function public.tema_predefinito()
returns text
language sql
stable
security definer
set search_path = public
as $$
    select coalesce(
        (select tema from public.parametri_team where singleton limit 1),
        'light'
    );
$$;

revoke all on function public.tema_predefinito() from public;
grant execute on function public.tema_predefinito() to anon, authenticated, service_role;

-- ── bucket logo-team: pubblico in lettura, immagini fino a 1 MB ─────────────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('logo-team', 'logo-team', true, 1048576,
        array['image/jpeg', 'image/gif', 'image/png', 'image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists logo_team_select on storage.objects;
create policy logo_team_select on storage.objects
    for select to public using (bucket_id = 'logo-team');
drop policy if exists logo_team_insert on storage.objects;
create policy logo_team_insert on storage.objects
    for insert to authenticated
    with check (bucket_id = 'logo-team' and public.has_permission('parametri.write'::text));
drop policy if exists logo_team_update on storage.objects;
create policy logo_team_update on storage.objects
    for update to authenticated
    using (bucket_id = 'logo-team' and public.has_permission('parametri.write'::text))
    with check (bucket_id = 'logo-team' and public.has_permission('parametri.write'::text));
drop policy if exists logo_team_delete on storage.objects;
create policy logo_team_delete on storage.objects
    for delete to authenticated
    using (bucket_id = 'logo-team' and public.has_permission('parametri.write'::text));

-- ── bucket privacy: PDF pubblico dell'informativa, fino a 10 MB ─────────────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('privacy', 'privacy', true, 10485760, array['application/pdf'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists privacy_pdf_select on storage.objects;
create policy privacy_pdf_select on storage.objects
    for select to public using (bucket_id = 'privacy');
drop policy if exists privacy_pdf_insert on storage.objects;
create policy privacy_pdf_insert on storage.objects
    for insert to authenticated
    with check (bucket_id = 'privacy' and public.has_permission('parametri.write'::text));
drop policy if exists privacy_pdf_update on storage.objects;
create policy privacy_pdf_update on storage.objects
    for update to authenticated
    using (bucket_id = 'privacy' and public.has_permission('parametri.write'::text))
    with check (bucket_id = 'privacy' and public.has_permission('parametri.write'::text));
drop policy if exists privacy_pdf_delete on storage.objects;
create policy privacy_pdf_delete on storage.objects
    for delete to authenticated
    using (bucket_id = 'privacy' and public.has_permission('parametri.write'::text));

-- ── bucket foto-profilo: privato, immagini fino a 5 MB ──────────────────────
-- Ogni utente scrive solo nella cartella del proprio profilo
-- (<profile_id>/...); la legge chi è collegato (avatar nelle liste e nel
-- check-in). Gli amministratori (security.admin) possono togliere le foto.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('foto-profilo', 'foto-profilo', false, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists foto_profilo_select on storage.objects;
create policy foto_profilo_select on storage.objects
    for select to authenticated using (bucket_id = 'foto-profilo');
drop policy if exists foto_profilo_insert on storage.objects;
create policy foto_profilo_insert on storage.objects
    for insert to authenticated
    with check (
        bucket_id = 'foto-profilo'
        and (storage.foldername(name))[1] = public.current_profile_id()::text
    );
drop policy if exists foto_profilo_update on storage.objects;
create policy foto_profilo_update on storage.objects
    for update to authenticated
    using (
        bucket_id = 'foto-profilo'
        and (storage.foldername(name))[1] = public.current_profile_id()::text
    );
drop policy if exists foto_profilo_delete on storage.objects;
create policy foto_profilo_delete on storage.objects
    for delete to authenticated
    using (
        bucket_id = 'foto-profilo'
        and ((storage.foldername(name))[1] = public.current_profile_id()::text
             or public.has_permission('security.admin'::text))
    );

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 05_template_doc_liberatoria.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- template_doc / template_doc_version: template dei documenti PDF (versionati,
-- con loghi), gestiti in Amministrazione › Template documenti. Stesso schema
-- di cycling_administration (tipi: liberatoria, privacy, altro).
-- =============================================================================

create table if not exists public.template_doc (
    id          uuid        not null default gen_random_uuid(),
    codice      text        not null,
    descrizione text        not null,
    tipo        text        not null default 'liberatoria',
    attivo      boolean     not null default true,
    created_by  uuid        references public.profiles (id),
    created_at  timestamptz not null default now(),
    updated_at  timestamptz not null default now(),
    constraint template_doc_pkey primary key (id),
    constraint chk_template_doc_codice check (codice ~ '^[A-Z0-9_]{2,60}$'),
    constraint chk_template_doc_descrizione check (length(btrim(descrizione)) > 0),
    constraint chk_template_doc_tipo check (tipo = any (array['liberatoria', 'privacy', 'altro']))
);

create unique index if not exists uq_template_doc_codice on public.template_doc (codice);
create index if not exists idx_template_doc_tipo_attivo on public.template_doc (tipo, attivo);

create table if not exists public.template_doc_version (
    id           uuid        not null default gen_random_uuid(),
    template_id  uuid        not null references public.template_doc (id) on delete cascade,
    versione     integer     not null,
    stato        text        not null default 'bozza',
    testo        text        not null,
    logo_paths   text[]      not null default '{}',
    created_by   uuid        references public.profiles (id),
    created_at   timestamptz not null default now(),
    published_at timestamptz,
    constraint template_doc_version_pkey primary key (id),
    constraint uq_template_doc_version unique (template_id, versione),
    constraint chk_template_doc_version_logos check (cardinality(logo_paths) <= 4),
    constraint chk_template_doc_version_num check (versione > 0),
    constraint chk_template_doc_version_stato check (stato = any (array['bozza', 'pubblicato', 'archiviato'])),
    constraint chk_template_doc_version_testo check (length(btrim(testo)) > 0)
);

create index if not exists idx_template_doc_version_template
    on public.template_doc_version (template_id, versione desc);
create unique index if not exists uq_template_doc_version_published
    on public.template_doc_version (template_id) where stato = 'pubblicato';

CREATE OR REPLACE FUNCTION public."template_doc_publish"(p_version_id uuid) RETURNS "void"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
declare v public.template_doc_version%rowtype;
begin
  if not public.has_permission('template.doc.write') then
    raise exception 'FORBIDDEN';
  end if;

  select * into v from public.template_doc_version where id = p_version_id for update;
  if not found then raise exception 'VERSION_NOT_FOUND'; end if;
  if v.stato = 'pubblicato' then return; end if;

  update public.template_doc_version
     set stato = 'archiviato'
   where template_id = v.template_id and stato = 'pubblicato';

  update public.template_doc_version
     set stato = 'pubblicato', published_at = now()
   where id = p_version_id;
end $$;

CREATE OR REPLACE FUNCTION public."template_doc_save"(p_template_id uuid, p_codice text, p_descrizione text, p_tipo text, p_attivo boolean, p_testo text, p_logo_paths text[], p_publish boolean DEFAULT false) RETURNS "uuid"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public'
    AS $$
declare
  v_tpl     uuid;
  v_latest  public.template_doc_version%rowtype;
  v_ver     uuid;
  v_profile uuid;
begin
  if not public.has_permission('template.doc.write') then
    raise exception 'FORBIDDEN';
  end if;

  select id into v_profile from public.profiles where auth_user_id = auth.uid();

  if p_template_id is null then
    insert into public.template_doc (codice, descrizione, tipo, attivo, created_by)
    values (upper(btrim(p_codice)), btrim(p_descrizione), p_tipo, p_attivo, v_profile)
    returning id into v_tpl;
  else
    update public.template_doc
       set descrizione = btrim(p_descrizione), tipo = p_tipo, attivo = p_attivo
     where id = p_template_id
    returning id into v_tpl;
    if not found then raise exception 'TEMPLATE_NOT_FOUND'; end if;
  end if;

  select * into v_latest from public.template_doc_version
   where template_id = v_tpl order by versione desc limit 1;

  if not found then
    insert into public.template_doc_version (template_id, versione, testo, logo_paths, created_by)
    values (v_tpl, 1, btrim(p_testo), coalesce(p_logo_paths, '{}'), v_profile)
    returning id into v_ver;
  elsif v_latest.stato = 'bozza' then
    update public.template_doc_version
       set testo = btrim(p_testo), logo_paths = coalesce(p_logo_paths, '{}')
     where id = v_latest.id;
    v_ver := v_latest.id;
  elsif v_latest.testo is distinct from btrim(p_testo)
     or v_latest.logo_paths is distinct from coalesce(p_logo_paths, '{}') then
    insert into public.template_doc_version (template_id, versione, testo, logo_paths, created_by)
    values (v_tpl, v_latest.versione + 1, btrim(p_testo), coalesce(p_logo_paths, '{}'), v_profile)
    returning id into v_ver;
  else
    v_ver := v_latest.id;
  end if;

  if p_publish then
    perform public.template_doc_publish(v_ver);
  end if;

  return v_ver;
exception
  when unique_violation then
    raise exception 'TEMPLATE_CODE_DUPLICATE';
end $$;

CREATE OR REPLACE FUNCTION public."template_doc_set_updated_at"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
begin
  new.updated_at := now();
  return new;
end $$;

CREATE OR REPLACE FUNCTION public."template_doc_version_guard"() RETURNS "trigger"
    LANGUAGE "plpgsql"
    AS $$
begin
  if old.stato <> 'bozza' and (
       new.testo is distinct from old.testo
    or new.logo_paths is distinct from old.logo_paths
    or new.versione <> old.versione
    or new.template_id <> old.template_id
  ) then
    raise exception 'TEMPLATE_VERSION_IMMUTABLE';
  end if;
  return new;
end $$;

create or replace trigger trg_template_doc_updated_at
    before update on public.template_doc
    for each row execute function public.template_doc_set_updated_at();
create or replace trigger trg_template_doc_version_guard
    before update on public.template_doc_version
    for each row execute function public.template_doc_version_guard();

create or replace view public.v_template_doc_list with (security_invoker = true) as
select t.id, t.codice, t.descrizione, t.tipo, t.attivo, t.created_at, t.updated_at,
       (select max(v.versione) from public.template_doc_version v
         where v.template_id = t.id) as ultima_versione,
       (select v.stato from public.template_doc_version v
         where v.template_id = t.id order by v.versione desc limit 1) as ultimo_stato,
       (select v.versione from public.template_doc_version v
         where v.template_id = t.id and v.stato = 'pubblicato') as versione_pubblicata
  from public.template_doc t;

alter table public.template_doc enable row level security;
alter table public.template_doc_version enable row level security;

drop policy if exists template_doc_select on public.template_doc;
create policy template_doc_select on public.template_doc for select to authenticated using (true);
drop policy if exists template_doc_insert on public.template_doc;
create policy template_doc_insert on public.template_doc for insert to authenticated
    with check (public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_update on public.template_doc;
create policy template_doc_update on public.template_doc for update to authenticated
    using (public.has_permission('template.doc.write'::text))
    with check (public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_delete on public.template_doc;
create policy template_doc_delete on public.template_doc for delete to authenticated
    using (public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_service on public.template_doc;
create policy template_doc_service on public.template_doc for all to service_role using (true) with check (true);

drop policy if exists template_doc_version_select on public.template_doc_version;
create policy template_doc_version_select on public.template_doc_version for select to authenticated using (true);
drop policy if exists template_doc_version_insert on public.template_doc_version;
create policy template_doc_version_insert on public.template_doc_version for insert to authenticated
    with check (public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_version_update on public.template_doc_version;
create policy template_doc_version_update on public.template_doc_version for update to authenticated
    using (public.has_permission('template.doc.write'::text))
    with check (public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_version_delete on public.template_doc_version;
create policy template_doc_version_delete on public.template_doc_version for delete to authenticated
    using (stato = 'bozza' and public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_version_service on public.template_doc_version;
create policy template_doc_version_service on public.template_doc_version for all to service_role using (true) with check (true);

grant select, insert, update, delete on public.template_doc, public.template_doc_version to authenticated;
grant all on public.template_doc, public.template_doc_version to service_role;
grant select on public.v_template_doc_list to authenticated, service_role;
revoke all on function public.template_doc_publish(uuid) from public, anon;
grant execute on function public.template_doc_publish(uuid) to authenticated, service_role;
revoke all on function public.template_doc_save(uuid, text, text, text, boolean, text, text[], boolean) from public, anon;
grant execute on function public.template_doc_save(uuid, text, text, text, boolean, text, text[], boolean) to authenticated, service_role;

-- =============================================================================
-- "Duplica" nell'elenco di template_doc_page.
--
-- template_doc_duplicate(p_source_template_id, p_codice, p_descrizione)
--   Crea un nuovo template_doc (nuova chiave id) copiando dal template attivo
--   indicato:
--     - template_doc:         tipo e attivo (codice e descrizione dal popup);
--     - template_doc_version: testo e logo_paths della versione pubblicata
--                             (in mancanza, dell'ultima versione), inseriti
--                             come versione 1 in stato 'bozza'.
--   Restituisce l'id del nuovo template.
--
--   I loghi non vengono ricaricati: logo_paths punta agli stessi file del
--   bucket template-doc-logos, che non vengono mai sovrascritti né rimossi
--   da template_doc_save (i nomi sono univoci), quindi possono essere
--   condivisi in sicurezza.
--
--   Errori: FORBIDDEN, TEMPLATE_NOT_FOUND, TEMPLATE_NOT_ACTIVE,
--           TEMPLATE_CODE_INVALID, TEMPLATE_DESCRIPTION_REQUIRED,
--           TEMPLATE_CODE_DUPLICATE.
-- =============================================================================

create or replace function public.template_doc_duplicate(
    p_source_template_id uuid,
    p_codice             text,
    p_descrizione        text
)
returns uuid
language plpgsql
set search_path to 'public'
as $$
declare
  v_source  public.template_doc%rowtype;
  v_version public.template_doc_version%rowtype;
  v_codice  text := upper(btrim(coalesce(p_codice, '')));
  v_desc    text := btrim(coalesce(p_descrizione, ''));
  v_profile uuid;
  v_tpl     uuid;
begin
  if not public.has_permission('template.doc.write') then
    raise exception 'FORBIDDEN';
  end if;

  if v_codice !~ '^[A-Z0-9_]{2,60}$' then
    raise exception 'TEMPLATE_CODE_INVALID';
  end if;
  if v_desc = '' then
    raise exception 'TEMPLATE_DESCRIPTION_REQUIRED';
  end if;

  select * into v_source
  from public.template_doc
  where id = p_source_template_id;
  if not found then raise exception 'TEMPLATE_NOT_FOUND'; end if;
  if not v_source.attivo then raise exception 'TEMPLATE_NOT_ACTIVE'; end if;

  -- Versione da copiare: la pubblicata, altrimenti l'ultima.
  select * into v_version
  from public.template_doc_version
  where template_id = v_source.id
  order by (stato = 'pubblicato') desc, versione desc
  limit 1;
  if not found then raise exception 'TEMPLATE_NOT_FOUND'; end if;

  select id into v_profile from public.profiles where auth_user_id = auth.uid();

  insert into public.template_doc (codice, descrizione, tipo, attivo, created_by)
  values (v_codice, v_desc, v_source.tipo, v_source.attivo, v_profile)
  returning id into v_tpl;

  insert into public.template_doc_version
      (template_id, versione, stato, testo, logo_paths, created_by)
  values
      (v_tpl, 1, 'bozza', v_version.testo, v_version.logo_paths, v_profile);

  return v_tpl;
exception
  when unique_violation then
    raise exception 'TEMPLATE_CODE_DUPLICATE';
end $$;

alter function public.template_doc_duplicate(uuid, text, text) owner to postgres;

comment on function public.template_doc_duplicate(uuid, text, text) is
    'Duplica un template documento attivo in un nuovo template (codice e descrizione nuovi) con versione 1 in bozza';

revoke all on function public.template_doc_duplicate(uuid, text, text) from public, anon;
grant execute on function public.template_doc_duplicate(uuid, text, text) to authenticated, service_role;


-- ── bucket template-doc-logos: loghi dei template (privato, letto dagli
--    utenti collegati; scrittura con template.doc.write) ──────────────────────
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('template-doc-logos', 'template-doc-logos', false, 1048576,
        array['image/png', 'image/jpeg'])
on conflict (id) do update
set file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists template_doc_logos_select on storage.objects;
create policy template_doc_logos_select on storage.objects
    for select to authenticated using (bucket_id = 'template-doc-logos');
drop policy if exists template_doc_logos_insert on storage.objects;
create policy template_doc_logos_insert on storage.objects
    for insert to authenticated
    with check (bucket_id = 'template-doc-logos' and public.has_permission('template.doc.write'::text));
drop policy if exists template_doc_logos_delete on storage.objects;
create policy template_doc_logos_delete on storage.objects
    for delete to authenticated
    using (bucket_id = 'template-doc-logos' and public.has_permission('template.doc.write'::text));

-- I loghi delle vecchie liberatorie restano nel bucket liberatoria-logos
-- (path 'liberatoria-logos/<path>' in logo_paths): devono restare leggibili.
drop policy if exists liberatoria_logos_select_authenticated on storage.objects;
create policy liberatoria_logos_select_authenticated on storage.objects
    for select to authenticated using (bucket_id = 'liberatoria-logos');

-- =============================================================================
-- LIBERATORIA DELLA GARA SU TEMPLATE_DOC
--   competitions.template_liberatoria_id : template (tipo liberatoria) scelto
--   liberatorie_atleti.template_version_id: versione firmata/stampata
-- Migrazione dati: ogni gara con una liberatoria_template diventa un
-- template_doc "LIB_<data gara>_<id>" con le stesse versioni (l'ultima
-- pubblicata, le precedenti archiviate); i segnaposto {{chiave}} diventano
-- <<chiave>>. La tabella liberatoria_template resta (storico) ma non è più
-- usata dall'app.
-- =============================================================================

alter table public.competitions
    add column if not exists template_liberatoria_id uuid
        references public.template_doc (id) on delete set null;
comment on column public.competitions.template_liberatoria_id is
    'Template della liberatoria (template_doc di tipo liberatoria): si usa la versione pubblicata';

alter table public.liberatorie_atleti
    add column if not exists template_version_id uuid
        references public.template_doc_version (id) on delete restrict;
alter table public.liberatorie_atleti alter column template_id drop not null;
comment on column public.liberatorie_atleti.template_version_id is
    'Versione del template (template_doc_version) usata per la liberatoria';

do $$
declare
    c        record;
    lt       record;
    v_tpl    uuid;
    v_ver    uuid;
    v_last   integer;
    v_codice text;
begin
    for c in
        select distinct comp.id, comp.descrizione, comp.dt_gara
          from public.competitions comp
          join public.liberatoria_template t on t.competition_id = comp.id
         where comp.template_liberatoria_id is null
    loop
        v_codice := upper('LIB_' || to_char(c.dt_gara, 'YYYYMMDD') || '_'
                          || substr(replace(c.id::text, '-', ''), 1, 6));
        insert into public.template_doc (codice, descrizione, tipo, attivo)
        values (v_codice, left('Liberatoria ' || coalesce(c.descrizione, ''), 200),
                'liberatoria', true)
        on conflict (codice) do update set descrizione = excluded.descrizione
        returning id into v_tpl;

        select max(versione) into v_last
          from public.liberatoria_template where competition_id = c.id;

        for lt in
            select * from public.liberatoria_template
             where competition_id = c.id
             order by versione
        loop
            insert into public.template_doc_version
                (template_id, versione, stato, testo, logo_paths, created_by,
                 created_at, published_at)
            values (
                v_tpl, lt.versione,
                case when lt.versione = v_last then 'pubblicato' else 'archiviato' end,
                regexp_replace(lt.testo, '\{\{\s*(\w+)\s*\}\}', '<<\1>>', 'g'),
                coalesce((select array_agg('liberatoria-logos/' || p order by ord)
                            from unnest(lt.logo_paths) with ordinality as x(p, ord)),
                         '{}'),
                lt.created_by, lt.created_at,
                case when lt.versione = v_last then lt.created_at end)
            on conflict (template_id, versione) do nothing
            returning id into v_ver;

            update public.liberatorie_atleti la
               set template_version_id = coalesce(v_ver,
                   (select id from public.template_doc_version
                     where template_id = v_tpl and versione = lt.versione))
             where la.template_id = lt.id
               and la.template_version_id is null;
        end loop;

        update public.competitions set template_liberatoria_id = v_tpl where id = c.id;
    end loop;
end $$;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 06_parametri_doc_mail.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- parametri_doc
-- Configura, per ogni funzionalità (pagina Flutter o edge function Supabase),
-- quali documenti PDF generare da template_doc e come trattarli:
--   crea        -> genera il PDF dal template pubblicato
--   allega_mail -> allega il PDF alla mail inviata dalla funzionalità
--   upload      -> carica il PDF nel bucket documenti della funzionalità
-- allega_mail e upload richiedono crea = true.
-- =============================================================================

create table if not exists public.parametri_doc (
    id               uuid        not null default gen_random_uuid(),
    pagina_function  text        not null,
    template_doc_id  uuid        not null,
    crea             boolean     not null default true,
    allega_mail      boolean     not null default false,
    upload           boolean     not null default false,
    ordine           integer     not null default 0,
    attivo           boolean     not null default true,
    note             text,
    created_by       uuid                 default auth.uid(),
    created_at       timestamptz not null default now(),
    updated_at       timestamptz not null default now(),

    constraint parametri_doc_pkey primary key (id),
    constraint parametri_doc_template_doc_fk
        foreign key (template_doc_id) references public.template_doc (id)
        on update cascade on delete restrict,
    constraint parametri_doc_funzione_template_uk
        unique (pagina_function, template_doc_id),
    -- es. registration_form.new, send-template-email
    constraint chk_parametri_doc_pagina_function
        check (pagina_function ~ '^[a-z0-9][a-z0-9_.\-]{1,99}$'),
    constraint chk_parametri_doc_crea
        check (crea or (not allega_mail and not upload)),
    constraint chk_parametri_doc_ordine
        check (ordine >= 0)
);

comment on table  public.parametri_doc is
    'Documenti PDF (template_doc) da produrre per ogni pagina/edge function e relativo trattamento';
comment on column public.parametri_doc.pagina_function is
    'Chiave della funzionalità: nome della pagina Dart (con eventuale azione, es. registration_form.new) o della edge function';
comment on column public.parametri_doc.template_doc_id is 'Template documento (template_doc.id)';
comment on column public.parametri_doc.crea is 'Genera il PDF dal template pubblicato';
comment on column public.parametri_doc.allega_mail is 'Allega il PDF alla mail inviata dalla funzionalità';
comment on column public.parametri_doc.upload is 'Carica il PDF nel bucket documenti della funzionalità';
comment on column public.parametri_doc.ordine is 'Ordine di generazione e di allegato';
comment on column public.parametri_doc.attivo is 'Se false la riga viene ignorata';

-- Lettura a runtime: righe attive di una funzionalità ordinate.
-- (l'indice univoco su (pagina_function, template_doc_id) copre già
-- le ricerche per sola pagina_function)
create index if not exists idx_parametri_doc_function_attivo
    on public.parametri_doc (pagina_function, ordine)
    where attivo;

-- FK: evita seq scan su template_doc in delete/update del template.
create index if not exists idx_parametri_doc_template_doc_id
    on public.parametri_doc (template_doc_id);

create or replace trigger trg_parametri_doc_updated_at
    before update on public.parametri_doc
    for each row execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- RLS
-- ----------------------------------------------------------------------------
alter table public.parametri_doc enable row level security;

-- Tutte le pagine che generano documenti devono poter leggere la configurazione.
drop policy if exists parametri_doc_select on public.parametri_doc;
create policy parametri_doc_select on public.parametri_doc
    for select to authenticated
    using (true);

drop policy if exists parametri_doc_insert on public.parametri_doc;
create policy parametri_doc_insert on public.parametri_doc
    for insert to authenticated
    with check (public.has_permission('parametri.write'::text));

drop policy if exists parametri_doc_update on public.parametri_doc;
create policy parametri_doc_update on public.parametri_doc
    for update to authenticated
    using (public.has_permission('parametri.write'::text))
    with check (public.has_permission('parametri.write'::text));

drop policy if exists parametri_doc_delete on public.parametri_doc;
create policy parametri_doc_delete on public.parametri_doc
    for delete to authenticated
    using (public.has_permission('parametri.write'::text));

-- Edge functions
drop policy if exists parametri_doc_service on public.parametri_doc;
create policy parametri_doc_service on public.parametri_doc
    for all to service_role
    using (true)
    with check (true);

grant select, insert, update, delete on table public.parametri_doc to authenticated;
grant all on table public.parametri_doc to service_role;


-- =============================================================================
-- parametri_mail
-- Configura, per ogni funzionalità (pagina Flutter o edge function Supabase),
-- quali mail (email_templates) inviare:
--   send_mail -> la mail viene inviata
-- Gli allegati sono i PDF configurati in parametri_doc con allega_mail = true
-- per la stessa pagina_function: vengono allegati a ogni mail inviata.
-- La mail viene inviata per template_code: la edge function send-template-email
-- usa sempre la versione attiva del template, nella lingua richiesta.
-- =============================================================================

create table if not exists public.parametri_mail (
    id                uuid        not null default gen_random_uuid(),
    pagina_function   text        not null,
    template_mail_id  uuid        not null,
    send_mail         boolean     not null default true,
    ordine            integer     not null default 0,
    attivo            boolean     not null default true,
    note              text,
    created_by        uuid                 default auth.uid(),
    created_at        timestamptz not null default now(),
    updated_at        timestamptz not null default now(),

    constraint parametri_mail_pkey primary key (id),
    constraint parametri_mail_template_mail_fk
        foreign key (template_mail_id) references public.email_templates (id)
        on update cascade on delete restrict,
    constraint parametri_mail_funzione_template_uk
        unique (pagina_function, template_mail_id),
    -- stesso formato di parametri_doc.pagina_function
    constraint chk_parametri_mail_pagina_function
        check (pagina_function ~ '^[a-z0-9][a-z0-9_.\-]{1,99}$'),
    constraint chk_parametri_mail_ordine
        check (ordine >= 0)
);

comment on table  public.parametri_mail is
    'Mail (email_templates) da inviare per ogni pagina/edge function';
comment on column public.parametri_mail.pagina_function is
    'Chiave della funzionalità: nome della pagina Dart (con eventuale azione, es. registration_form.new) o della edge function';
comment on column public.parametri_mail.template_mail_id is
    'Template mail (email_templates.id); l''invio usa il suo template_code';
comment on column public.parametri_mail.send_mail is 'Invia la mail';
comment on column public.parametri_mail.ordine is 'Ordine di invio';
comment on column public.parametri_mail.attivo is 'Se false la riga viene ignorata';

create index if not exists idx_parametri_mail_function_attivo
    on public.parametri_mail (pagina_function, ordine)
    where attivo;

create index if not exists idx_parametri_mail_template_mail_id
    on public.parametri_mail (template_mail_id);

create or replace trigger trg_parametri_mail_updated_at
    before update on public.parametri_mail
    for each row execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- RLS
-- ----------------------------------------------------------------------------
alter table public.parametri_mail enable row level security;

drop policy if exists parametri_mail_select on public.parametri_mail;
create policy parametri_mail_select on public.parametri_mail
    for select to authenticated
    using (true);

drop policy if exists parametri_mail_insert on public.parametri_mail;
create policy parametri_mail_insert on public.parametri_mail
    for insert to authenticated
    with check (public.has_permission('parametri.write'::text));

drop policy if exists parametri_mail_update on public.parametri_mail;
create policy parametri_mail_update on public.parametri_mail
    for update to authenticated
    using (public.has_permission('parametri.write'::text))
    with check (public.has_permission('parametri.write'::text));

drop policy if exists parametri_mail_delete on public.parametri_mail;
create policy parametri_mail_delete on public.parametri_mail
    for delete to authenticated
    using (public.has_permission('parametri.write'::text));

drop policy if exists parametri_mail_service on public.parametri_mail;
create policy parametri_mail_service on public.parametri_mail
    for all to service_role
    using (true)
    with check (true);

grant select, insert, update, delete on table public.parametri_mail to authenticated;
grant all on table public.parametri_mail to service_role;


create or replace function public.parametri_mail_codes(p_pagina_function text)
returns table (template_code text)
language sql
stable
security definer
set search_path = public
as $$
    select t.template_code
    from public.parametri_mail pm
    join public.email_templates t on t.id = pm.template_mail_id
    where pm.pagina_function = p_pagina_function
      and pm.attivo
      and pm.send_mail
    group by t.template_code
    order by min(pm.ordine), t.template_code;
$$;

comment on function public.parametri_mail_codes(text) is
    'Codici template mail da inviare per una funzionalità (parametri_mail attivi con send_mail)';

revoke all on function public.parametri_mail_codes(text) from public;
grant execute on function public.parametri_mail_codes(text) to authenticated, service_role;


-- ----------------------------------------------------------------------------
-- Righe iniziali: i template finora fissi nel codice di Boulder Competition.
--   athlete_registration_page         REG_ATLETA    (auto-registrazione)
--   profile_form.new                  REG_ATLETA    (utente creato dal gestionale)
--   athlete_competition_registration  REG_GARA      (iscrizione dall'app)
--   import_competition_csv            REG_GARA_CSV  (import iscritti da CSV)
--   athlete_login.reset_password      RESET_PASSWORD (se il template esiste)
-- Per un codice si usa la versione attiva (default per prima); se non ce n'è
-- una attiva, l'ultima versione. I template mancanti si aggiungono poi dal
-- tab Mail dei parametri.
-- ----------------------------------------------------------------------------
with by_code as (
    select distinct on (t.template_code) t.template_code, t.id
      from public.email_templates t
     where t.template_code in ('REG_ATLETA', 'REG_GARA', 'REG_GARA_CSV', 'RESET_PASSWORD')
     order by t.template_code,
              (t.status = 'active') desc,
              t.is_default desc,
              t.version desc
),
v (pagina_function, template_code, note) as (
    values
        ('athlete_registration_page',        'REG_ATLETA',     'Registrazione atleta dall''app'),
        ('profile_form.new',                 'REG_ATLETA',     'Credenziali nuovo utente'),
        ('athlete_competition_registration', 'REG_GARA',       'Conferma iscrizione alla gara (app)'),
        ('import_competition_csv',           'REG_GARA_CSV',   'Benvenuto iscritti importati da CSV'),
        ('athlete_login.reset_password',     'RESET_PASSWORD', 'Password provvisoria (password dimenticata)')
)
insert into public.parametri_mail (pagina_function, template_mail_id, send_mail, ordine, note)
select v.pagina_function, c.id, true, 1, v.note
  from v join by_code c on c.template_code = v.template_code
on conflict (pagina_function, template_mail_id) do nothing;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 07_email.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- email_variabili: catalogo delle variabili utilizzabili nei template mail.
--
-- Una riga per variabile. Il catalogo è la fonte unica per:
--   - la pagina di definizione dei template (il popup "Nuova variabile"
--     propone solo queste variabili, con tipo ed etichetta già impostati);
--   - il servizio centralizzato di send-template-email, che calcola il
--     valore di ogni variabile a partire dal contesto ricevuto dal chiamante
--     (profilo, iscrizione alla gara, gara), così che pagine ed edge
--     function non trattino più le variabili.
--
-- sorgente_tabella / sorgente_campo sono DOCUMENTALI: dicono da dove arriva
-- il valore, ma non vengono usati per costruire query. Il calcolo vero è la
-- funzione indicata in "resolver", implementata in send-template-email.
-- Aggiungere una variabile = una riga qui + (se nuova) la sua funzione di
-- calcolo. Per questo il catalogo si modifica solo con le migration.
-- =============================================================================

create table if not exists public.email_variabili (
    codice              text        not null,
    etichetta           text        not null,
    descrizione         text,
    data_type           public.email_template_variable_type not null default 'text',

    -- Id che il chiamante può passare nel contesto per questa variabile,
    -- in ordine di preferenza. Vuoto = non serve contesto (es. SENDERNAME).
    -- Dall'iscrizione si ricavano anche la gara e il profilo dell'atleta.
    contesti            text[]      not null default '{}',

    -- true = il valore non è nel database e lo passa il chiamante
    -- (es. PASSWORD, generata al momento). Mai calcolata dal servizio.
    fornita_dal_chiamante boolean   not null default false,

    -- Valore sensibile: non va mai registrato nei log né letto dal database.
    sensibile           boolean     not null default false,

    sorgente_tabella    text,
    sorgente_campo      text,

    -- Chiave della funzione di calcolo in send-template-email.
    resolver            text        not null,

    -- Impaginazione speciale del valore nell'HTML (nessuna in Boulder
    -- Competition); null = testo normale.
    rendering           text,

    -- Lunghezza massima del valore (default del servizio: 1000).
    max_length          integer,

    -- Variabile equivalente: stesso valore, tenuta per compatibilità con i
    -- template esistenti. Da non proporre nei template nuovi.
    alias_di            text,

    ordine              integer     not null default 0,
    attivo              boolean     not null default true,
    created_at          timestamptz not null default now(),
    updated_at          timestamptz not null default now(),

    constraint email_variabili_pkey primary key (codice),
    constraint email_variabili_alias_fk
        foreign key (alias_di) references public.email_variabili (codice),
    constraint chk_email_variabili_codice
        check (codice ~ '^[A-Z][A-Z0-9_]*$'),
    constraint chk_email_variabili_etichetta
        check (length(btrim(etichetta)) > 0),
    constraint chk_email_variabili_contesti
        check (contesti <@ array['profilo', 'iscrizione', 'gara']::text[]),
    constraint chk_email_variabili_chiamante
        check (not fornita_dal_chiamante or cardinality(contesti) = 0),
    constraint chk_email_variabili_sensibile
        check (not sensibile or fornita_dal_chiamante),
    constraint chk_email_variabili_rendering
        check (rendering is null),
    constraint chk_email_variabili_max_length
        check (max_length is null or max_length > 0),
    constraint chk_email_variabili_alias
        check (alias_di is null or alias_di <> codice)
);

comment on table public.email_variabili is
    'Catalogo delle variabili utilizzabili nei template mail e loro origine';
comment on column public.email_variabili.contesti is
    'Id di contesto accettati, in ordine di preferenza: profilo, iscrizione, gara';
comment on column public.email_variabili.fornita_dal_chiamante is
    'Il valore non è nel database: lo passa il chiamante (es. PASSWORD)';
comment on column public.email_variabili.sensibile is
    'Valore sensibile: mai nei log, mai letto dal database';
comment on column public.email_variabili.sorgente_tabella is
    'Documentale: tabella/vista da cui arriva il valore';
comment on column public.email_variabili.sorgente_campo is
    'Documentale: campo o calcolo da cui arriva il valore';
comment on column public.email_variabili.resolver is
    'Chiave della funzione di calcolo in send-template-email';
comment on column public.email_variabili.rendering is
    'Impaginazione speciale nell''HTML; null = testo';
comment on column public.email_variabili.alias_di is
    'Variabile equivalente tenuta per compatibilità: non proporla nei template nuovi';

create index if not exists idx_email_variabili_attivo_ordine
    on public.email_variabili (ordine)
    where attivo;

create or replace trigger trg_email_variabili_updated_at
    before update on public.email_variabili
    for each row execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- RLS: lettura per tutti gli utenti autenticati (pagina template, pagine
-- che consultano il catalogo); scrittura solo service_role / migration,
-- perché ogni riga deve avere una funzione di calcolo nel codice.
-- ----------------------------------------------------------------------------
alter table public.email_variabili enable row level security;

drop policy if exists email_variabili_select on public.email_variabili;
create policy email_variabili_select on public.email_variabili
    for select to authenticated
    using (true);

drop policy if exists email_variabili_service on public.email_variabili;
create policy email_variabili_service on public.email_variabili
    for all to service_role
    using (true)
    with check (true);

grant select on table public.email_variabili to authenticated;
grant all on table public.email_variabili to service_role;

-- ----------------------------------------------------------------------------
-- Righe del catalogo: le variabili usate oggi dai template di Boulder
-- Competition. Il valore passato dal chiamante, se c'è, ha la precedenza su
-- quello calcolato (template esistenti invariati).
-- ----------------------------------------------------------------------------
insert into public.email_variabili (
    codice, etichetta, descrizione, data_type, contesti, fornita_dal_chiamante,
    sensibile, sorgente_tabella, sorgente_campo, resolver, ordine
) values
    ('NOME_ATLETA', 'Nome atleta', 'Nome dell''atleta (iscrizione o profilo)',
     'text', array['iscrizione', 'profilo'], false, false,
     'registrations / profiles', 'nome', 'atleta_nome', 10),
    ('COGNOME_ATLETA', 'Cognome atleta', 'Cognome dell''atleta (iscrizione o profilo)',
     'text', array['iscrizione', 'profilo'], false, false,
     'registrations / profiles', 'cognome', 'atleta_cognome', 20),
    ('NOME_COMPLETO', 'Nome completo', 'Nome e cognome dell''atleta',
     'text', array['iscrizione', 'profilo'], false, false,
     'registrations / profiles', 'nome || '' '' || cognome', 'atleta_nome_completo', 30),
    ('SOCIETA', 'Società', 'Società indicata nell''iscrizione',
     'text', array['iscrizione'], false, false,
     'registrations', 'societa', 'iscrizione_societa', 40),
    ('PETTORALE', 'Pettorale', 'Numero di pettorale',
     'number', array['iscrizione'], false, false,
     'registrations', 'pettorale', 'iscrizione_pettorale', 50),
    ('CATEGORIA', 'Categoria', 'Categoria dell''iscrizione',
     'text', array['iscrizione'], false, false,
     'registrations + categories', 'categories.nome', 'iscrizione_categoria', 60),
    ('TURNO', 'Turno', 'Turno dell''iscrizione (primo / secondo), se la gara è a turni',
     'text', array['iscrizione'], false, false,
     'registrations', 'is_first_turn / is_second_turn', 'iscrizione_turno', 70),
    ('DESC_GARA', 'Gara', 'Descrizione della gara',
     'text', array['iscrizione', 'gara'], false, false,
     'competitions', 'descrizione', 'gara_descrizione', 100),
    ('DT_GARA', 'Data gara', 'Data della gara',
     'date', array['iscrizione', 'gara'], false, false,
     'competitions', 'dt_gara', 'gara_data', 110),
    ('RIEPILOGO_GARA', 'Riepilogo gara', 'Gara, data e turno su una riga',
     'text', array['iscrizione'], false, false,
     'competitions + registrations', 'descrizione — data — turno', 'gara_riepilogo', 120),
    ('SENDERNAME', 'Mittente', 'Mittente delle mail (tab Generali dei parametri)',
     'text', array[]::text[], false, false,
     'parametri_team', 'sender_name', 'team_sender_name', 300),
    ('PASSWORD', 'Password provvisoria',
     'Password provvisoria del nuovo utente o del reset: la passa il chiamante, mai letta dal database',
     'text', array[]::text[], true, true,
     null, 'generata da create-athlete-user / reset-athlete-password', 'chiamante', 400)
on conflict (codice) do nothing;

-- =============================================================================
-- "Duplica da" nel popup "Nuovo template" di email_templates_page.
--
-- duplicate_email_template(p_source_template_id, p_template_code, p_language,
--                          p_description)
--   Crea una nuova BOZZA (nuova chiave id) copiando dal template attivo
--   indicato:
--     - email_templates:          subject e html_body;
--     - email_template_variables: tutte le variabili dichiarate.
--   Codice, lingua e descrizione arrivano dal popup. La versione è la
--   successiva disponibile per (codice, lingua), come in createDraft.
--
--   email_template_assets NON viene copiata: storage_path è UNIQUE e il file
--   nello storage appartiene al template di origine. Le immagini restano
--   comunque visibili perché html_body le referenzia con l'URL pubblico del
--   file originale; nuove immagini si caricano sulla bozza come sempre.
-- =============================================================================

create or replace function public.duplicate_email_template(
    p_source_template_id uuid,
    p_template_code      text,
    p_language           text,
    p_description        text default null
)
returns public.email_templates
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
  v_source       public.email_templates;
  v_new          public.email_templates;
  v_code         text := upper(trim(coalesce(p_template_code, '')));
  v_language     text := trim(coalesce(p_language, ''));
  v_next_version integer;
begin
  if not public.is_email_template_admin() then
    raise exception 'Not authorized';
  end if;

  select *
  into v_source
  from public.email_templates
  where id = p_source_template_id;

  if not found then
    raise exception 'Source template not found';
  end if;
  if v_source.status <> 'active' then
    raise exception 'Only active templates can be duplicated';
  end if;

  -- Serializza le creazioni concorrenti sulla stessa coppia (codice, lingua);
  -- il vincolo unique (codice, lingua, versione) resta la protezione finale.
  perform pg_advisory_xact_lock(
    hashtext('email_templates:' || v_code || ':' || v_language)
  );

  select coalesce(max(version), 0) + 1
  into v_next_version
  from public.email_templates
  where template_code = v_code
    and language = v_language;

  insert into public.email_templates (
    template_code,
    language,
    version,
    status,
    subject,
    html_body,
    description,
    is_default,
    created_by
  ) values (
    v_code,
    v_language,
    v_next_version,
    'draft',
    v_source.subject,
    v_source.html_body,
    nullif(trim(coalesce(p_description, '')), ''),
    false,
    auth.uid()
  )
  returning * into v_new;

  insert into public.email_template_variables (
    template_id,
    variable_code,
    label,
    description,
    data_type,
    required,
    default_value,
    validation,
    example_value
  )
  select
    v_new.id,
    v.variable_code,
    v.label,
    v.description,
    v.data_type,
    v.required,
    v.default_value,
    v.validation,
    v.example_value
  from public.email_template_variables v
  where v.template_id = v_source.id;

  return v_new;
end;
$$;

alter function public.duplicate_email_template(uuid, text, text, text) owner to postgres;

comment on function public.duplicate_email_template(uuid, text, text, text) is
    'Crea una bozza copiando oggetto, corpo e variabili da un template attivo (popup Nuovo template > Duplica da)';

revoke all on function public.duplicate_email_template(uuid, text, text, text) from public, anon;
grant execute on function public.duplicate_email_template(uuid, text, text, text) to authenticated, service_role;

-- =============================================================================
-- Bottone "Elimina" di email_template_editor_page.
--
-- Si può eliminare solo una bozza MAI pubblicata e non usata da nessuna parte:
--   1. status = 'draft';
--   2. nessun'altra riga con lo stesso (template_code, language): le versioni
--      sono progressive per codice+lingua, quindi se esiste un'altra versione
--      il template è già stato pubblicato (o lo sarà) e la bozza fa parte
--      della sua storia;
--   3. nessun riferimento all'id del template:
--        - FK verso email_templates non in cascade (lette dal catalogo, così
--          una tabella aggiunta in futuro viene controllata da sola):
--          parametri_mail.template_mail_id, event_notifications.email_id, ...
-- email_template_variables e email_template_assets sono dati della bozza
-- stessa (FK on delete cascade) e vengono cancellati con lei. I file delle
-- immagini nello storage restano (le policy non permettono di cancellare
-- asset 'ready'): sono file orfani senza effetti.
--
--   email_template_eliminabile(id) -> jsonb
--     {"eliminabile": true}
--     {"eliminabile": false, "motivo": "not_found" | "not_draft" | "versions"
--                                      | "references",
--      "riferimenti": "parametri mail (1), notifiche eventi (2)"}
--   delete_email_template_draft(id)
--     ripete il controllo sotto lock e cancella; altrimenti eccezione.
-- =============================================================================

create or replace function public.email_template_eliminabile(p_template_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
    v_template public.email_templates;
    r          record;
    v_n        bigint;
    v_label    text;
    v_counts   jsonb := '{}'::jsonb;
    v_refs     text;
begin
    if not public.is_email_template_admin() then
        raise exception 'Not authorized';
    end if;

    select * into v_template
      from public.email_templates
     where id = p_template_id;

    if not found then
        return jsonb_build_object('eliminabile', false, 'motivo', 'not_found');
    end if;

    if v_template.status <> 'draft' then
        return jsonb_build_object('eliminabile', false, 'motivo', 'not_draft');
    end if;

    if exists (
        select 1
          from public.email_templates t
         where t.template_code = v_template.template_code
           and t.language      = v_template.language
           and t.id           <> v_template.id
    ) then
        return jsonb_build_object('eliminabile', false, 'motivo', 'versions');
    end if;

    -- FK verso email_templates che non cancellano in cascata.
    for r in
        select c.conrelid::regclass         as tbl,
               c.conrelid::regclass::text   as tbl_name,
               a.attname                    as col
          from pg_constraint c
          join pg_attribute a
            on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
         where c.contype = 'f'
           and c.confrelid = 'public.email_templates'::regclass
           and array_length(c.conkey, 1) = 1
           and c.confdeltype <> 'c'
    loop
        execute format('select count(*) from %s where %I = $1', r.tbl, r.col)
           into v_n
          using p_template_id;
        if v_n = 0 then
            continue;
        end if;

        v_label := case replace(r.tbl_name, 'public.', '')
            when 'parametri_mail'      then 'parametri mail'
            else replace(r.tbl_name, 'public.', '')
        end;
        v_counts := jsonb_set(
            v_counts, array[v_label],
            to_jsonb(coalesce((v_counts ->> v_label)::bigint, 0) + v_n));
    end loop;

    select string_agg(format('%s (%s)', key, value), ', ' order by key)
      into v_refs
      from jsonb_each_text(v_counts);

    if v_refs is not null then
        return jsonb_build_object(
            'eliminabile', false,
            'motivo',      'references',
            'riferimenti', v_refs);
    end if;

    return jsonb_build_object('eliminabile', true);
end;
$$;

alter function public.email_template_eliminabile(uuid) owner to postgres;

comment on function public.email_template_eliminabile(uuid) is
    'Dice se un template mail si può eliminare (bozza mai pubblicata, senza altre versioni e non referenziata) e perché no';

revoke all on function public.email_template_eliminabile(uuid) from public, anon;
grant execute on function public.email_template_eliminabile(uuid) to authenticated, service_role;


create or replace function public.delete_email_template_draft(p_template_id uuid)
returns void
language plpgsql
security definer
set search_path to 'public', 'pg_temp'
as $$
declare
    v_template public.email_templates;
    v_check    jsonb;
begin
    if not public.is_email_template_admin() then
        raise exception 'Not authorized';
    end if;

    select * into v_template
      from public.email_templates
     where id = p_template_id;

    if not found then
        raise exception 'Template version not found';
    end if;

    -- Stesso lock di duplicate_email_template: nessuna nuova versione della
    -- coppia (codice, lingua) può nascere mentre si controlla e si cancella.
    perform pg_advisory_xact_lock(
        hashtext('email_templates:' || v_template.template_code || ':' || v_template.language)
    );

    perform 1
       from public.email_templates
      where id = p_template_id
        for update;

    v_check := public.email_template_eliminabile(p_template_id);
    if not coalesce((v_check ->> 'eliminabile')::boolean, false) then
        raise exception 'Template non eliminabile: %',
            coalesce(v_check ->> 'riferimenti', v_check ->> 'motivo');
    end if;

    -- Variabili e asset cancellati in cascata (FK on delete cascade).
    delete from public.email_templates
     where id = p_template_id
       and status = 'draft';
end;
$$;

alter function public.delete_email_template_draft(uuid) owner to postgres;

comment on function public.delete_email_template_draft(uuid) is
    'Elimina una bozza di template mail mai pubblicata e non referenziata (vedi email_template_eliminabile)';

revoke all on function public.delete_email_template_draft(uuid) from public, anon;
grant execute on function public.delete_email_template_draft(uuid) to authenticated, service_role;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 08_campanella_cancellazioni_push.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- Campanella del gestionale: segnalazioni agli amministratori delle
-- operazioni fatte dagli atleti dall'app (non dal gestionale).
--   tipo 'atleta'     : nuovo atleta registrato dall'app (create-athlete-user)
--   tipo 'iscrizione' : iscrizione a una gara fatta dall'app
-- Lette con il permesso notifiche.admin.read; ogni amministratore le toglie
-- cliccandole (admin_notifiche_lette).
-- =============================================================================

create table if not exists public.admin_notifiche (
    id          uuid        not null default gen_random_uuid(),
    created_at  timestamptz not null default now(),
    tipo        text        not null,
    azione      text        not null,
    profile_id  uuid        references public.profiles (id) on delete cascade,
    record_id   uuid,
    dettagli    jsonb       not null default '{}'::jsonb,
    created_by  uuid        references public.profiles (id) on delete set null,
    constraint admin_notifiche_pkey primary key (id),
    constraint admin_notifiche_tipo_check check (tipo in ('atleta', 'iscrizione')),
    constraint admin_notifiche_azione_check check (azione in ('insert', 'update', 'delete'))
);

comment on table public.admin_notifiche is
    'Segnalazioni agli amministratori (campanella gestionale): nuovi atleti e iscrizioni alle gare fatte dall''app';

create index if not exists admin_notifiche_created_at_idx
    on public.admin_notifiche (created_at desc);

create table if not exists public.admin_notifiche_lette (
    notifica_id uuid        not null references public.admin_notifiche (id) on delete cascade,
    profile_id  uuid        not null references public.profiles (id) on delete cascade,
    letta_at    timestamptz not null default now(),
    constraint admin_notifiche_lette_pkey primary key (notifica_id, profile_id)
);

alter table public.admin_notifiche enable row level security;
alter table public.admin_notifiche_lette enable row level security;

drop policy if exists admin_notifiche_select on public.admin_notifiche;
create policy admin_notifiche_select on public.admin_notifiche
    for select to authenticated using (public.has_permission('notifiche.admin.read'));
drop policy if exists admin_notifiche_service on public.admin_notifiche;
create policy admin_notifiche_service on public.admin_notifiche
    for all to service_role using (true) with check (true);
drop policy if exists admin_notifiche_lette_select on public.admin_notifiche_lette;
create policy admin_notifiche_lette_select on public.admin_notifiche_lette
    for select to authenticated using (profile_id = public.current_profile_id());

grant select on public.admin_notifiche, public.admin_notifiche_lette to authenticated;
grant all on public.admin_notifiche, public.admin_notifiche_lette to service_role;

-- Scrittura dall'app dell'atleta: l'atleta è sempre l'utente collegato; per
-- le iscrizioni l'iscrizione deve essere sua. I dettagli sono letti qui dal
-- database (p_extra li integra, es. iscrizione già cancellata).
create or replace function public.notifica_admin_da_app(
    p_tipo      text,
    p_azione    text,
    p_record_id uuid  default null,
    p_extra     jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
    v_profile uuid := public.current_profile_id();
    v_row     jsonb;
begin
    if v_profile is null then
        raise exception 'Utente non autenticato';
    end if;

    if p_tipo = 'iscrizione' and p_record_id is not null then
        select jsonb_build_object(
                   'competition_id', r.competition_id,
                   'descrizione', c.descrizione,
                   'dt_gara', c.dt_gara,
                   'categoria', cat.nome,
                   'pettorale', r.pettorale)
          into v_row
          from public.registrations r
          join public.competitions c on c.id = r.competition_id
          left join public.categories cat on cat.id = r.category_id
         where r.id = p_record_id
           and r.profile_id = v_profile;
        if v_row is null and p_azione <> 'delete' then
            raise exception 'Iscrizione % non appartiene all''utente collegato', p_record_id;
        end if;
    end if;

    insert into public.admin_notifiche
        (tipo, azione, profile_id, record_id, dettagli, created_by)
    values
        (p_tipo, p_azione, v_profile, p_record_id,
         coalesce(v_row, '{}'::jsonb) || coalesce(p_extra, '{}'::jsonb),
         v_profile);
end;
$$;

revoke all on function public.notifica_admin_da_app(text, text, uuid, jsonb) from public, anon;
grant execute on function public.notifica_admin_da_app(text, text, uuid, jsonb) to authenticated;

create or replace function public.admin_notifiche_da_leggere()
returns table (
    id         uuid,
    created_at timestamptz,
    tipo       text,
    azione     text,
    profile_id uuid,
    record_id  uuid,
    dettagli   jsonb,
    cognome    text,
    nome       text
)
language sql
stable
security definer
set search_path = public
as $$
    select n.id, n.created_at, n.tipo, n.azione, n.profile_id, n.record_id,
           n.dettagli,
           coalesce(p.cognome, n.dettagli ->> 'cognome')::text,
           coalesce(p.nome, n.dettagli ->> 'nome')::text
      from public.admin_notifiche n
      left join public.profiles p on p.id = n.profile_id
     where public.has_permission('notifiche.admin.read')
       and not exists (
           select 1 from public.admin_notifiche_lette l
            where l.notifica_id = n.id
              and l.profile_id = public.current_profile_id())
     order by n.created_at desc
     limit 500;
$$;

revoke all on function public.admin_notifiche_da_leggere() from public, anon;
grant execute on function public.admin_notifiche_da_leggere() to authenticated;

create or replace function public.segna_admin_notifica_letta(p_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
    insert into public.admin_notifiche_lette (notifica_id, profile_id)
    select p_id, public.current_profile_id()
     where public.has_permission('notifiche.admin.read')
       and public.current_profile_id() is not null
    on conflict do nothing;
$$;

revoke all on function public.segna_admin_notifica_letta(uuid) from public, anon;
grant execute on function public.segna_admin_notifica_letta(uuid) to authenticated;

create or replace function public.segna_tutte_admin_notifiche_lette()
returns void
language sql
security definer
set search_path = public
as $$
    insert into public.admin_notifiche_lette (notifica_id, profile_id)
    select n.id, public.current_profile_id()
      from public.admin_notifiche n
     where public.has_permission('notifiche.admin.read')
       and public.current_profile_id() is not null
    on conflict do nothing;
$$;

revoke all on function public.segna_tutte_admin_notifiche_lette() from public, anon;
grant execute on function public.segna_tutte_admin_notifiche_lette() to authenticated;

-- =============================================================================
-- Richieste di cancellazione dell'account (requisito Google Play / App Store).
-- L'atleta conferma con la password dalla pagina Account dell'app; gli
-- amministratori le vedono nella campanella finché non le segnano come evase.
-- =============================================================================

create table if not exists public.richieste_cancellazione (
    id            uuid        not null default gen_random_uuid(),
    created_at    timestamptz not null default now(),
    profile_id    uuid        references public.profiles (id) on delete set null,
    email         text,
    cognome       text,
    nome          text,
    motivo        text,
    stato         text        not null default 'aperta',
    evasa_at      timestamptz,
    evasa_by      uuid        references public.profiles (id) on delete set null,
    note_admin    text,
    constraint richieste_cancellazione_pkey primary key (id),
    constraint richieste_cancellazione_stato_check check (stato in ('aperta', 'evasa'))
);

create index if not exists richieste_cancellazione_stato_idx
    on public.richieste_cancellazione (stato, created_at desc);
create unique index if not exists richieste_cancellazione_aperta_uq
    on public.richieste_cancellazione (profile_id) where stato = 'aperta';

alter table public.richieste_cancellazione enable row level security;

drop policy if exists richieste_cancellazione_select on public.richieste_cancellazione;
create policy richieste_cancellazione_select on public.richieste_cancellazione
    for select to authenticated
    using (public.has_permission('notifiche.admin.read')
           or profile_id = public.current_profile_id());

grant select on public.richieste_cancellazione to authenticated;
grant all on public.richieste_cancellazione to service_role;

create or replace function public.richiedi_cancellazione_account(p_motivo text default null)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
    v_profile uuid := public.current_profile_id();
    v_id      uuid;
begin
    if v_profile is null then
        raise exception 'Utente non autenticato';
    end if;

    select id into v_id
      from public.richieste_cancellazione
     where profile_id = v_profile and stato = 'aperta';
    if v_id is not null then
        return v_id;
    end if;

    insert into public.richieste_cancellazione (profile_id, email, cognome, nome, motivo)
    select p.id, p.email, p.cognome, p.nome, nullif(trim(p_motivo), '')
      from public.profiles p
     where p.id = v_profile
    returning id into v_id;

    return v_id;
end;
$$;

revoke all on function public.richiedi_cancellazione_account(text) from public, anon;
grant execute on function public.richiedi_cancellazione_account(text) to authenticated;

create or replace function public.evadi_richiesta_cancellazione(p_id uuid, p_note text default null)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
    if not public.has_permission('notifiche.admin.read') then
        raise exception 'Permesso negato';
    end if;
    update public.richieste_cancellazione
       set stato = 'evasa', evasa_at = now(),
           evasa_by = public.current_profile_id(),
           note_admin = nullif(trim(p_note), '')
     where id = p_id and stato = 'aperta';
end;
$$;

revoke all on function public.evadi_richiesta_cancellazione(uuid, text) from public, anon;
grant execute on function public.evadi_richiesta_cancellazione(uuid, text) to authenticated;

-- realtime: campanella aggiornata al volo
do $$
begin
    if not exists (select 1 from pg_publication_tables
                    where pubname = 'supabase_realtime' and schemaname = 'public'
                      and tablename = 'admin_notifiche') then
        alter publication supabase_realtime add table public.admin_notifiche;
    end if;
    if not exists (select 1 from pg_publication_tables
                    where pubname = 'supabase_realtime' and schemaname = 'public'
                      and tablename = 'richieste_cancellazione') then
        alter publication supabase_realtime add table public.richieste_cancellazione;
    end if;
end;
$$;

-- =============================================================================
-- Notifiche push libere agli atleti (gestionale, menu Notifiche)
--   member_push_log: registro dei messaggi inviati (stesso nome di cycling)
--   push_atleti_destinatari(): atleti selezionabili (profili con ruolo athlete)
-- =============================================================================

create table if not exists public.member_push_log (
    id          uuid        not null default gen_random_uuid(),
    text_it     text        not null,
    text_en     text,
    profile_ids uuid[]      not null default '{}',
    recipients  integer     not null default 0,
    devices     integer     not null default 0,
    sent        integer     not null default 0,
    created_by  uuid                 default auth.uid(),
    created_at  timestamptz not null default now(),
    constraint member_push_log_pkey primary key (id)
);

comment on table public.member_push_log is 'Notifiche push inviate dal gestionale agli atleti selezionati (menu Notifiche)';
create index if not exists idx_member_push_log_created_at on public.member_push_log (created_at desc);

alter table public.member_push_log enable row level security;
drop policy if exists member_push_log_select on public.member_push_log;
create policy member_push_log_select on public.member_push_log
    for select to authenticated
    using (public.has_role('admin'::text) or public.has_permission('notifiche.atleti.write'::text));
drop policy if exists member_push_log_service on public.member_push_log;
create policy member_push_log_service on public.member_push_log
    for all to service_role using (true) with check (true);
grant select on public.member_push_log to authenticated;
grant all on public.member_push_log to service_role;

create or replace function public.push_atleti_destinatari()
returns table (id uuid, cognome text, nome text)
language sql
stable
security definer
set search_path = public
as $$
    select distinct p.id, p.cognome::text, p.nome::text
      from public.profiles p
      join public.user_roles ur on ur.profile_id = p.id
      join public.roles r on r.id = ur.role_id
     where r.code = 'athlete'
       and (public.has_role('admin') or public.has_permission('notifiche.atleti.write'))
     order by 2, 3;
$$;

revoke all on function public.push_atleti_destinatari() from public, anon;
grant execute on function public.push_atleti_destinatari() to authenticated;

-- ── menu del gestionale: Notifiche e Parametri ──────────────────────────────
insert into public.menus (label, route, icon, display_order, parent_id, visible, mobile, desktop, mobile_amm)
select v.label, v.route, v.icon,
       (select coalesce(max(display_order), 0) from public.menus) + v.ord,
       null, true, false, true, false
  from (values ('Notifiche', '/notifiche-atleti', 'notifications', 10),
               ('Parametri', '/parametri', 'tune', 20)) as v(label, route, icon, ord)
 where not exists (select 1 from public.menus m where m.route = v.route);

insert into public.menu_translations (menu_id, locale, label)
select m.id, t.locale, t.label
  from public.menus m
  join (values ('/notifiche-atleti', 'it', 'Notifiche'),
               ('/notifiche-atleti', 'en', 'Notifications'),
               ('/parametri', 'it', 'Parametri'),
               ('/parametri', 'en', 'Settings')) as t(route, locale, label)
    on t.route = m.route
 where not exists (select 1 from public.menu_translations x
                    where x.menu_id = m.id and x.locale = t.locale);

insert into public.role_menus (role_id, menu_id)
select r.id, m.id
  from public.roles r
  join public.menus m on m.route in ('/notifiche-atleti', '/parametri')
 where r.code = 'admin'
on conflict do nothing;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 09_audit_log.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- Log / trace delle operazioni sul database (pagina /security/log)
--
--   - public.audit_log: una riga per ogni INSERT / UPDATE / DELETE sulle
--     tabelle di public (tutte, tranne keep_alive e audit_log stessa):
--     chi (profilo, email, nominativo, ruoli applicativi in quel momento,
--     ruolo del database), cosa (tabella, chiave, operazione, valori prima /
--     dopo, campi cambiati), quando (data/ora, transazione) e da dove
--     (app, servizio, sql; IP e user agent della richiesta).
--     atleta_id (profilo dell'atleta) e competition_id sono ricavati dalla
--     riga per le ricerche veloci.
--   - nessuno può modificarla o cancellarla dall'app: la scrive solo il
--     trigger; la legge chi ha il permesso security.log.read (ruolo admin).
--   - le edge function con la chiave di servizio possono indicare l'utente
--     che le ha avviate con l'header x-actor-profile-id (considerato solo
--     per il ruolo service_role, non falsificabile dagli utenti).
--   - le procedure SQL possono indicare la provenienza con
--     set local audit.source = '...'.
--   - conservazione: 5 anni, pulizia mensile con pg_cron.
--   - audit_enable_table / audit_disable_table per le tabelle future.
-- =============================================================================

-- ── permesso ────────────────────────────────────────────────────────────────
insert into public.permissions (permission_code, activity)
values ('security.log.read', 'Consultazione log / trace delle operazioni')
on conflict (permission_code) do update set activity = excluded.activity;

insert into public.role_permissions (role_id, permission_id)
select r.id, p.id
from public.roles r
cross join public.permissions p
where r.code = 'admin'
  and p.permission_code = 'security.log.read'
on conflict do nothing;

-- ── tabella ─────────────────────────────────────────────────────────────────
create table if not exists public.audit_log (
    id              bigint generated always as identity primary key,
    ts              timestamptz not null default clock_timestamp(),
    tx_id           bigint      not null default txid_current(),
    table_name      text        not null,
    operation       text        not null,
    record_id       text,
    old_data        jsonb,
    new_data        jsonb,
    changed_fields  text[],
    profile_id      uuid,
    auth_user_id    uuid,
    user_email      text,
    user_name       text,
    app_roles       text[],
    db_role         text        not null default current_user,
    jwt_role        text,
    source          text        not null,
    client_ip       text,
    user_agent      text,
    atleta_id       uuid,
    competition_id  uuid,
    constraint chk_audit_log_operation
        check (operation in ('INSERT', 'UPDATE', 'DELETE'))
);

comment on table public.audit_log is
    'Log / trace delle operazioni sulle tabelle (trigger audit_log_change). In UPDATE old_data/new_data contengono solo i campi cambiati.';
comment on column public.audit_log.profile_id is 'Profilo che ha eseguito l''operazione (null per sql / servizio senza x-actor-profile-id)';
comment on column public.audit_log.app_roles is 'Codici dei ruoli applicativi del profilo nel momento dell''operazione';
comment on column public.audit_log.source is 'authenticated | anon | service_role | sql | valore di audit.source';
comment on column public.audit_log.atleta_id is 'Profilo dell''atleta a cui si riferisce la riga (per la ricerca)';
comment on column public.audit_log.competition_id is 'Gara a cui si riferisce la riga (per la ricerca)';

create index if not exists idx_audit_log_ts        on public.audit_log (ts desc);
create index if not exists idx_audit_log_profile   on public.audit_log (profile_id, ts desc) where profile_id is not null;
create index if not exists idx_audit_log_atleta    on public.audit_log (atleta_id, ts desc)      where atleta_id is not null;
create index if not exists idx_audit_log_gara      on public.audit_log (competition_id, ts desc) where competition_id is not null;
create index if not exists idx_audit_log_table     on public.audit_log (table_name, ts desc);

alter table public.audit_log enable row level security;

drop policy if exists audit_log_select on public.audit_log;
create policy audit_log_select on public.audit_log
    for select to authenticated
    using (public.has_permission('security.log.read'));

-- solo lettura per tutti: scrive esclusivamente il trigger (proprietario postgres)
revoke all on public.audit_log from anon, authenticated, service_role;
grant select on public.audit_log to authenticated, service_role;

-- ── valori sensibili mai salvati in chiaro ──────────────────────────────────
create or replace function public.audit_mask(p_data jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
    select coalesce(
        jsonb_object_agg(
            key,
            case when key ~* '(token|password|secret|api_?key)' and value <> 'null'::jsonb
                 then '"***"'::jsonb else value end),
        '{}'::jsonb)
    from jsonb_each(p_data);
$$;

-- ── trigger ─────────────────────────────────────────────────────────────────
-- TG_ARGV[0] = colonne della chiave primaria separate da virgola
create or replace function public.audit_log_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_old      jsonb;
    v_new      jsonb;
    v_row      jsonb;
    v_changed  text[];
    v_claims   jsonb;
    v_headers  jsonb;
    v_jwt_role text;
    v_uid      uuid;
    v_profile  uuid;
    v_email    text;
    v_name     text;
    v_roles    text[];
    v_source   text;
    v_record   text;
    v_atleta   uuid;
    v_gara     uuid;
    v_uuid_re  constant text :=
        '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
begin
    if tg_op <> 'INSERT' then v_old := to_jsonb(old); end if;
    if tg_op <> 'DELETE' then v_new := to_jsonb(new); end if;
    v_row := coalesce(v_new, v_old);

    if tg_op = 'UPDATE' then
        select array_agg(k order by k) into v_changed
          from jsonb_object_keys(v_new) k
         where v_new -> k is distinct from v_old -> k;
        -- update senza cambiamenti reali: niente da registrare
        if v_changed is null then
            return null;
        end if;
    end if;

    -- chiave del record
    select string_agg(v_row ->> c, '|') into v_record
      from unnest(string_to_array(tg_argv[0], ',')) c;

    -- atleta e gara collegati (per la ricerca)
    begin
        if tg_table_name = 'profiles' then
            v_atleta := (v_row ->> 'id')::uuid;
        elsif tg_table_name = 'registrations' then
            v_atleta := (v_row ->> 'profile_id')::uuid;
        elsif v_row ? 'profile_id'
              and tg_table_name not in ('user_roles', 'admin_notifiche_lette') then
            v_atleta := (v_row ->> 'profile_id')::uuid;
        elsif v_row ? 'registration_id' then
            select r.profile_id, r.competition_id into v_atleta, v_gara
              from public.registrations r
             where r.id = (v_row ->> 'registration_id')::uuid;
        end if;
        if tg_table_name = 'competitions' then
            v_gara := (v_row ->> 'id')::uuid;
        elsif v_row ? 'competition_id' then
            v_gara := (v_row ->> 'competition_id')::uuid;
        end if;
    exception when others then
        null;  -- un valore non uuid non deve bloccare l'operazione
    end;

    -- chi: dalla richiesta API (JWT) o dalla sessione SQL
    v_claims  := nullif(current_setting('request.jwt.claims', true), '')::jsonb;
    v_headers := nullif(current_setting('request.headers', true), '')::jsonb;
    v_jwt_role := v_claims ->> 'role';
    if v_claims ->> 'sub' ~ v_uuid_re then
        v_uid := (v_claims ->> 'sub')::uuid;
    end if;

    if v_uid is not null then
        select p.id into v_profile from public.profiles p where p.auth_user_id = v_uid;
    elsif v_jwt_role = 'service_role' and v_headers ->> 'x-actor-profile-id' ~ v_uuid_re then
        v_profile := (v_headers ->> 'x-actor-profile-id')::uuid;
    end if;

    if v_profile is not null then
        select p.email, trim(concat_ws(' ', p.cognome, p.nome)), coalesce(v_uid, p.auth_user_id)
          into v_email, v_name, v_uid
          from public.profiles p where p.id = v_profile;
        select array_agg(r.code::text order by r.code) into v_roles
          from public.user_roles ur join public.roles r on r.id = ur.role_id
         where ur.profile_id = v_profile;
    end if;

    v_source := coalesce(nullif(current_setting('audit.source', true), ''),
                         v_jwt_role,
                         case when v_claims is null then 'sql' else 'unknown' end);

    -- in modifica salvo solo i campi cambiati
    if tg_op = 'UPDATE' then
        select jsonb_object_agg(k, v_old -> k), jsonb_object_agg(k, v_new -> k)
          into v_old, v_new
          from unnest(v_changed) k;
    end if;

    insert into public.audit_log (
        table_name, operation, record_id, old_data, new_data, changed_fields,
        profile_id, auth_user_id, user_email, user_name, app_roles,
        jwt_role, source, client_ip, user_agent, atleta_id, competition_id)
    values (
        tg_table_name, tg_op, v_record,
        case when v_old is null then null else public.audit_mask(v_old) end,
        case when v_new is null then null else public.audit_mask(v_new) end,
        v_changed,
        v_profile, v_uid, v_email, nullif(v_name, ''), v_roles,
        v_jwt_role, v_source,
        nullif(trim(split_part(coalesce(v_headers ->> 'x-forwarded-for',
                                        v_headers ->> 'x-real-ip', ''), ',', 1)), ''),
        v_headers ->> 'user-agent',
        v_atleta, v_gara);

    return null;
end;
$$;

-- ── attivazione / disattivazione per tabella ────────────────────────────────
create or replace function public.audit_enable_table(p_table regclass)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_pk text;
    v_name text;
begin
    select c.relname into v_name from pg_class c where c.oid = p_table;
    if v_name in ('audit_log', 'keep_alive') then
        raise exception 'La tabella % non va tracciata', v_name;
    end if;
    -- colonne della chiave primaria (se manca: tutte le colonne non generate)
    select string_agg(a.attname, ',' order by array_position(i.indkey::int2[], a.attnum))
      into v_pk
      from pg_index i
      join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any(i.indkey)
     where i.indrelid = p_table and i.indisprimary;
    if v_pk is null then
        select string_agg(a.attname, ',' order by a.attnum) into v_pk
          from pg_attribute a
         where a.attrelid = p_table and a.attnum > 0 and not a.attisdropped
           and a.attgenerated = '';
    end if;
    execute format('drop trigger if exists trg_audit_log on %s', p_table);
    execute format(
        'create trigger trg_audit_log after insert or update or delete on %s
           for each row execute function public.audit_log_change(%L)',
        p_table, v_pk);
end;
$$;

create or replace function public.audit_disable_table(p_table regclass)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
    execute format('drop trigger if exists trg_audit_log on %s', p_table);
end;
$$;

-- tabelle tracciate (per il filtro della pagina di consultazione)
create or replace function public.audit_log_tables()
returns setof text
language sql
stable
security definer
set search_path = ''
as $$
    select c.relname::text
      from pg_trigger t
      join pg_class c on c.oid = t.tgrelid
      join pg_namespace n on n.oid = c.relnamespace
     where t.tgname = 'trg_audit_log' and n.nspname = 'public'
       and public.has_permission('security.log.read')
     order by 1;
$$;

-- pulizia delle righe più vecchie del periodo di conservazione
create or replace function public.audit_log_purge(p_keep interval default interval '5 years')
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare v_n bigint;
begin
    delete from public.audit_log where ts < now() - p_keep;
    get diagnostics v_n = row_count;
    return v_n;
end;
$$;

revoke all on function public.audit_log_change()            from public, anon, authenticated, service_role;
revoke all on function public.audit_enable_table(regclass)  from public, anon, authenticated, service_role;
revoke all on function public.audit_disable_table(regclass) from public, anon, authenticated, service_role;
revoke all on function public.audit_log_purge(interval)     from public, anon, authenticated, service_role;
revoke all on function public.audit_log_tables()            from public, anon;
grant execute on function public.audit_log_tables() to authenticated;

-- ── attivazione su tutte le tabelle di public ───────────────────────────────
do $$
declare
    r record;
    n int := 0;
begin
    for r in
        select c.oid::regclass as tbl
          from pg_class c
          join pg_namespace ns on ns.oid = c.relnamespace
         where ns.nspname = 'public'
           and c.relkind in ('r', 'p')
           and not c.relispartition
           and c.relname not in ('audit_log', 'keep_alive')
         order by c.relname
    loop
        perform public.audit_enable_table(r.tbl);
        n := n + 1;
    end loop;
    raise notice 'audit_log: trigger attivato su % tabelle', n;
end $$;

-- ── conservazione: ogni primo del mese alle 03:30, righe oltre 5 anni ───────
-- (cron.schedule con lo stesso nome aggiorna il job esistente)
-- (solo se l'estensione pg_cron è attiva: Database › Extensions)
do $do$
begin
    if exists (select 1 from pg_extension where extname = 'pg_cron') then
        perform cron.schedule(
            'audit-log-purge',
            '30 3 1 * *',
            $cron$ select public.audit_log_purge(interval '5 years'); $cron$
        );
    else
        raise notice 'pg_cron non attivo: pulizia del log non schedulata';
    end if;
end $do$;

-- >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
-- 10_cancellazione_utente.sql
-- <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
-- =============================================================================
-- Cancellazione utente (Sicurezza › Utenti › Cancella, edge function
-- delete-athlete-user, solo service_role).
--
--   riferimenti_bloccanti_profilo(profilo)
--     record con FK RESTRICT / NO ACTION verso il profilo che impediscono di
--     cancellare l'utenza (null se cancellabile)
--   cancella_dati_utente(profilo, autore)   (opzione "Cancello tutti i dati")
--     - blocca se l'utente è autore di gare, template o import
--     - toglie l'utente come operatore dalle liberatorie degli altri
--     - cancella le sue iscrizioni (risultati e liberatorie a cascata), i
--       dispositivi, i token email, le righe degli import CSV con la sua
--       email; anonimizza le richieste di cancellazione e lo toglie dagli
--       elenchi delle notifiche push
--     - restituisce i file da togliere dai bucket (foto, liberatorie firmate)
--   pulisci_log_profilo(profilo)
--     dopo la cancellazione toglie dal log le righe del profilo
-- =============================================================================

create or replace function public.riferimenti_bloccanti_profilo(p_profile_id uuid)
returns text
language plpgsql
stable
security definer
set search_path = public
as $$
declare
    r        record;
    v_n      bigint;
    v_label  text;
    v_counts jsonb := '{}'::jsonb;
    v_result text;
begin
    for r in
        select c.conrelid::regclass as tbl,
               c.conrelid::regclass::text as tbl_name,
               a.attname as col
          from pg_constraint c
          join pg_attribute a
            on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
         where c.contype = 'f'
           and c.confrelid = 'public.profiles'::regclass
           and array_length(c.conkey, 1) = 1
           and c.confdeltype in ('r', 'a')
    loop
        execute format('select count(*) from %s where %I = $1', r.tbl, r.col)
           into v_n using p_profile_id;
        if v_n = 0 then
            continue;
        end if;
        v_label := case replace(r.tbl_name, 'public.', '')
            when 'competitions'         then 'gare'
            when 'import_jobs'          then 'import CSV'
            when 'liberatoria_template' then 'liberatorie (vecchi template)'
            when 'liberatorie_atleti'   then 'liberatorie raccolte come operatore'
            when 'template_doc'         then 'template documenti'
            when 'template_doc_version' then 'versioni template documenti'
            else replace(r.tbl_name, 'public.', '')
        end;
        v_counts := jsonb_set(v_counts, array[v_label],
            to_jsonb(coalesce((v_counts ->> v_label)::bigint, 0) + v_n));
    end loop;

    select string_agg(format('%s (%s)', key, value), ', ' order by key)
      into v_result
      from jsonb_each_text(v_counts);
    return v_result;
end;
$$;

revoke all on function public.riferimenti_bloccanti_profilo(uuid) from public, anon, authenticated;
grant execute on function public.riferimenti_bloccanti_profilo(uuid) to service_role;

create or replace function public.cancella_dati_utente(
    p_profile_id uuid,
    p_actor_id   uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    v_email  text;
    v_auth   uuid;
    v_photo  text;
    v_regs   uuid[];
    v_block  text;
    v_files  jsonb;
    v_rows   uuid[];
    v_req    uuid[];
begin
    select p.email, p.auth_user_id, p.path_photo
      into v_email, v_auth, v_photo
      from profiles p where p.id = p_profile_id;
    if not found then
        raise exception 'Profilo % non trovato', p_profile_id;
    end if;

    -- 1. record creati per la società: blocco
    select string_agg(format('%s (%s)', t, n), ', ') into v_block
      from (
        select 'gare' t, count(*) n from competitions where created_by = p_profile_id
        union all select 'import CSV', count(*) from import_jobs where created_by = p_profile_id
        union all select 'liberatorie (vecchi template)', count(*) from liberatoria_template where created_by = p_profile_id
        union all select 'template documenti', count(*) from template_doc where created_by = p_profile_id
        union all select 'versioni template documenti', count(*) from template_doc_version where created_by = p_profile_id
      ) x
     where n > 0;
    if v_block is not null then
        raise exception 'Impossibile cancellare tutti i dati: l''utente risulta autore di record della società: %', v_block;
    end if;

    -- operatore delle liberatorie degli altri atleti: resta la liberatoria
    update liberatorie_atleti set operatore_id = null where operatore_id = p_profile_id;

    select coalesce(array_agg(r.id), '{}') into v_regs
      from registrations r where r.profile_id = p_profile_id;

    -- 2. file da togliere dai bucket
    select coalesce(jsonb_agg(jsonb_build_object('bucket', 'liberatorie-firmate', 'path', l.pdf_path)), '[]'::jsonb)
      into v_files
      from liberatorie_atleti l
     where l.registration_id = any(v_regs) and l.pdf_path is not null;
    if coalesce(v_photo, '') <> '' then
        v_files := v_files || jsonb_build_array(jsonb_build_object('bucket', 'foto-profilo', 'path', v_photo));
    end if;

    -- 3. iscrizioni (risultati e liberatorie a cascata)
    delete from registrations where id = any(v_regs);

    update member_push_log
       set profile_ids = array(select x from unnest(profile_ids) x where x <> p_profile_id)
     where p_profile_id = any(profile_ids);

    select coalesce(array_agg(id), '{}') into v_req
      from richieste_cancellazione where profile_id = p_profile_id;
    update richieste_cancellazione
       set cognome = null, nome = null, email = null, motivo = null,
           stato = 'evasa',
           evasa_at = coalesce(evasa_at, now()),
           evasa_by = coalesce(evasa_by, p_actor_id),
           note_admin = concat_ws(' - ', nullif(note_admin, ''), 'dati cancellati')
     where id = any(v_req);

    -- 4. altri riferimenti
    if v_auth is not null then
        delete from user_devices where auth_user_id = v_auth;
    end if;
    if v_email is not null then
        delete from email_send_tokens where lower(email) = lower(v_email);
        select coalesce(array_agg(r.id), '{}') into v_rows
          from import_job_rows r
         where lower(r.raw_row) like '%' || lower(v_email) || '%';
        delete from import_job_rows where id = any(v_rows);
    end if;

    -- 5. log: via le righe con i suoi dati
    delete from audit_log
     where atleta_id = p_profile_id
        or (table_name = 'registrations' and record_id = any(array(select x::text from unnest(v_regs) x)))
        or (table_name = 'richieste_cancellazione' and record_id = any(array(select x::text from unnest(v_req) x)))
        or (table_name = 'import_job_rows' and record_id = any(array(select x::text from unnest(coalesce(v_rows, '{}'::uuid[])) x)))
        or (v_auth is not null and table_name = 'user_devices'
            and coalesce(old_data, new_data) ->> 'auth_user_id' = v_auth::text);

    insert into audit_log (table_name, operation, record_id, profile_id, source)
    values ('profiles', 'DELETE', p_profile_id::text, p_actor_id, 'cancellazione_completa_dati');

    return jsonb_build_object(
        'iscrizioni', coalesce(array_length(v_regs, 1), 0),
        'files', v_files);
end;
$$;

create or replace function public.pulisci_log_profilo(p_profile_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
    delete from audit_log
     where (table_name = 'profiles' and record_id = p_profile_id::text)
        or (table_name in ('user_roles', 'admin_notifiche_lette')
            and coalesce(old_data, new_data) ->> 'profile_id' = p_profile_id::text);
    update audit_log
       set user_email = null, user_name = null
     where profile_id = p_profile_id;
$$;

revoke all on function public.cancella_dati_utente(uuid, uuid) from public, anon, authenticated;
revoke all on function public.pulisci_log_profilo(uuid)        from public, anon, authenticated;
grant execute on function public.cancella_dati_utente(uuid, uuid) to service_role;
grant execute on function public.pulisci_log_profilo(uuid)        to service_role;
