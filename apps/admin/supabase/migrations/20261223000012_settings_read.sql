-- 10.4 Settings page: admins with settings.read can list app_settings.
-- Writes stay on the existing customization.write / settings.write policies.

drop policy if exists app_settings_select on public.app_settings;
create policy app_settings_select on public.app_settings
  for select to authenticated
  using (
    (select public.has_permission('customization.read'))
    or (select public.has_permission('settings.read'))
  );
