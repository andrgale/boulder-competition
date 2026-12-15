-- =============================================================================
-- Menu Notifiche: il ruolo admin vede la voce /notifiche-atleti (messaggi agli
-- atleti selezionati). La voce /push-notification (Notifiche gara) resta: vedi
-- 20261214140000_menu_notifiche_gara.sql.
-- =============================================================================

insert into public.role_menus (role_id, menu_id)
select r.id, m.id
  from public.roles r
  join public.menus m on m.route = '/notifiche-atleti'
 where r.code = 'admin'
on conflict do nothing;
