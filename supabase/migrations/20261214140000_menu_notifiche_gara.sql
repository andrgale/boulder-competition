-- =============================================================================
-- Notifiche gara (/push-notification): messaggio push agli iscritti della
-- gara aperta (tutti, primo / secondo turno, finalisti). È la funzionalità
-- originale di Boulder Competition e resta accanto al menu Notifiche
-- (/notifiche-atleti, messaggi agli atleti selezionati).
--   - se la voce non c'è più (versione precedente di 20261214130000 già
--     applicata) viene ricreata
--   - etichetta "Notifiche gara", per distinguerla da "Notifiche"
--   - visibile al ruolo admin; la pagina richiede notifiche.atleti.write
-- =============================================================================

insert into public.menus (label, route, icon, display_order, parent_id, visible, mobile, desktop, mobile_amm)
select 'Notifiche gara', '/push-notification', 'notifications',
       coalesce((select display_order from public.menus where route = '/notifiche-atleti'),
                (select coalesce(max(display_order), 0) + 10 from public.menus)),
       null, true, false, true, false
 where not exists (select 1 from public.menus where route = '/push-notification');

update public.menus
   set label = 'Notifiche gara', icon = coalesce(icon, 'notifications')
 where route = '/push-notification';

insert into public.menu_translations (menu_id, locale, label)
select m.id, t.locale, t.label
  from public.menus m
 cross join (values ('it', 'Notifiche gara'), ('en', 'Competition notifications')) as t(locale, label)
 where m.route = '/push-notification'
on conflict (menu_id, locale) do update set label = excluded.label;

insert into public.role_menus (role_id, menu_id)
select r.id, m.id
  from public.roles r
  join public.menus m on m.route = '/push-notification'
 where r.code = 'admin'
on conflict do nothing;
