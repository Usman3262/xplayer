-- The catalog sync keeps running when the app is minimized (Android: a
-- foreground "data sync" service with a small notification). Before, going
-- to the background stopped it and the lists stayed empty until the app was
-- reopened (user report 4 Dec). Off = stop on minimize, as before.
insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('cache.sync_in_background', 'cache', 'bool', 'true', 'true', '{}',
   'Keep loading panel lists while the app is minimized')
on conflict (key) do nothing;
