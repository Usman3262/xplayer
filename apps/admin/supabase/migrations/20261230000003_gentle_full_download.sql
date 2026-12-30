-- 30 Dec 2026 (user: "go ahead with the gentler download"). stream4k's
-- Cloudflare rate-limited the network (HTTP 429, error 1015) after the full
-- Stalker download ran 3 categories at once, 300 ms apart (~2–3 requests/s).
-- New live values: one category at a time, 1 s between requests (the apps'
-- built-in defaults are the same from 6.0.41). Published like Publish
-- (snapshot + audit row; log_audit() needs an admin session). Checked before:
-- no other unpublished changes (draft = live config v52).
do $$
declare
  v bigint;
begin
  update public.app_settings set value = '1'::jsonb, default_value = '1'::jsonb
   where key = 'cache.full_download_parallel';
  update public.app_settings set value = '1000'::jsonb, default_value = '1000'::jsonb
   where key = 'cache.sync_gap_ms';

  insert into public.config_versions (snapshot, notes, published_by)
  values (public.build_app_config_snapshot(), 'Gentler panel download: 1 category at a time, 1 s gap', null)
  returning version into v;
  insert into public.audit_logs (actor_id, action, entity, entity_id, before, after, meta)
  values (null, 'publish', 'app_config', v::text,
          jsonb_build_object('cache.full_download_parallel', 3, 'cache.sync_gap_ms', 300),
          jsonb_build_object('cache.full_download_parallel', 1, 'cache.sync_gap_ms', 1000),
          jsonb_build_object('notes', 'Gentler panel download (Cloudflare 429 on stream4k)',
                             'via', 'migration 20261230000003'));
end $$;
