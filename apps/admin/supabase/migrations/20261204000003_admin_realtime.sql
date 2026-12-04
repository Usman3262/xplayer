-- Live admin panel: publish the admin / config tables to Supabase Realtime so open
-- admin pages refresh themselves when something changes (another admin, a publish,
-- a match update). Realtime applies each table's SELECT RLS per subscriber, so an
-- admin only hears about rows they may read; apps never subscribe to these.
--
-- Not published on purpose:
--   * catalog tables (global_*) — big and busy (project rule: no realtime on catalog);
--   * profiles / user_devices / user_library — user-owned; DELETE events are not
--     RLS-filtered (they carry the row id), and admins read these via RPCs anyway.
--     The admin page covers them with a light refresh while the tab is visible.
do $$
declare
  t text;
begin
  foreach t in array array[
    'audit_logs', 'config_versions', 'app_settings', 'feature_flags', 'feature_overrides',
    'app_versions', 'maintenance_windows', 'onboarding_panel_types', 'app_themes',
    'home_sections', 'home_section_items', 'banners', 'top10_lists', 'top10_items',
    'sports_matches', 'sports_competitions', 'admin_user_roles'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;
