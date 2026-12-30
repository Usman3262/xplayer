-- 13.5 (user, 2026-12-30): "activate the Onn theme".
-- Switches the active theme from "XPlayer black & red" (blue tokens) to the
-- "Onn Player (black & red)" preset, then publishes a config version exactly
-- like publish_app_config (same snapshot builder, audit row), because the
-- admin UI has no "switch theme" control and publishing needs an admin
-- session. Checked before: the only other unpublished draft changes are the
-- two banner-trailer settings from 20261230000001 (same values as the app's
-- built-in defaults). The old theme row is kept (inactive) to switch back.
do $$
declare
  v bigint;
begin
  if not exists (select 1 from public.app_themes where name = 'Onn Player (black & red)') then
    raise exception 'Onn Player theme preset missing (run 20261230000001 first)';
  end if;
  update public.app_themes set is_active = false where is_active and name <> 'Onn Player (black & red)';
  update public.app_themes set is_active = true where name = 'Onn Player (black & red)';

  insert into public.config_versions (snapshot, notes, published_by)
  values (public.build_app_config_snapshot(), 'Onn Player theme (black & red) + banner trailer settings', null)
  returning version into v;
  -- log_audit() needs an admin session; a migration writes the same row
  -- directly (actor = null = system).
  insert into public.audit_logs (actor_id, action, entity, entity_id, before, after, meta)
  values (null, 'publish', 'app_config', v::text,
          jsonb_build_object('theme', 'XPlayer black & red'),
          jsonb_build_object('theme', 'Onn Player (black & red)'),
          jsonb_build_object('notes', 'Onn Player theme (black & red) + banner trailer settings',
                             'via', 'migration 20261230000002'));
end $$;
