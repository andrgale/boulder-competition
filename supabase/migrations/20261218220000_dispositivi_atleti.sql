-- =============================================================================
-- Dispositivi degli atleti (pagina /security/dispositivi)
--
-- user_devices ha RLS "solo i propri dispositivi": letta dall'app mostrerebbe
-- solo quelli dell'utente collegato. Serve una funzione SECURITY DEFINER,
-- riservata a chi ha il permesso security.admin (lo stesso della pagina).
--
-- Una riga per atleta (profilo con ruolo athlete) con almeno un dispositivo registrato. Non
-- restituisce il token delle notifiche.
--   telefono: 'ios', 'android', 'ios_android' (entrambi) o 'web' (solo browser)
-- =============================================================================
create or replace function public.elenco_dispositivi_atleti()
returns table (
    profile_id     uuid,
    cognome        text,
    nome           text,
    telefono       text,
    ultimo_accesso timestamptz
)
language plpgsql
stable
security definer
set search_path to 'public'
as $$
begin
    if not public.has_permission('security.admin') then
        raise exception 'Forbidden' using errcode = '42501';
    end if;

    return query
    select p.id,
           p.cognome::text,
           p.nome::text,
           case
               when bool_or(d.platform = 'ios')
                and bool_or(d.platform = 'android') then 'ios_android'
               when bool_or(d.platform = 'ios')     then 'ios'
               when bool_or(d.platform = 'android') then 'android'
               else 'web'
           end,
           max(d.last_seen_at)
      from public.profiles p
      join public.user_devices d on d.auth_user_id = p.auth_user_id
     where exists (
               select 1
                 from public.user_roles ur
                 join public.roles r on r.id = ur.role_id
                where ur.profile_id = p.id
                  and r.code = 'athlete'
           )
     group by p.id, p.cognome, p.nome
     order by lower(p.cognome), lower(p.nome);
end;
$$;

revoke all on function public.elenco_dispositivi_atleti() from public, anon;
grant execute on function public.elenco_dispositivi_atleti() to authenticated, service_role;

comment on function public.elenco_dispositivi_atleti() is
    'Sicurezza › Dispositivi (permesso security.admin): atleti con dispositivi registrati, tipo di telefono e ultimo accesso';
