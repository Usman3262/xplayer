-- User 2026-12-31: the privacy page's Contact line showed an admin hint
-- ("A public support email can be set in Admin → Settings (app.support_email)").
-- Real address on the website + the app setting filled (published below).
update public.site_pages
   set body = replace(body,
         'Use Help & Support in the app. A public support email can be set in Admin → Settings (`app.support_email`).',
         'E-mail **[support@onnplayer.com](mailto:support@onnplayer.com)** or use Help & Support in the app. To delete your account, see [onnplayer.com/delete-account](https://onnplayer.com/delete-account).')
 where slug = 'privacy';

update public.app_settings set value = '"support@onnplayer.com"'::jsonb where key = 'app.support_email';

-- Publish so the apps get the address (same as admin Publish; audit row).
do $$
declare v bigint;
begin
  insert into public.config_versions (snapshot, notes, published_by)
  values (public.build_app_config_snapshot(), 'Support e-mail support@onnplayer.com', null)
  returning version into v;
  insert into public.audit_logs (actor_id, action, entity, entity_id, after, meta)
  values (null, 'publish', 'app_config', v::text, jsonb_build_object('app.support_email', 'support@onnplayer.com'),
          jsonb_build_object('via', 'migration 20261231000008'));
end $$;
