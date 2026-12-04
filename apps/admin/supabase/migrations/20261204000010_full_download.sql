-- Full catalog download for panels that list on demand (Stalker / Ministra,
-- or a panel too slow for whole lists): after the quick warm-up the app reads
-- every category page by page in the background, so the whole catalog is on
-- the device (counts, search, rails) instead of only the categories opened.
-- The panel's request cap (providers.request_concurrency) still applies.
insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('cache.full_download', 'cache', 'bool', 'true', 'true', '{}',
   'Download the whole catalog in the background on on-demand panels (Stalker)'),
  ('cache.full_download_parallel', 'cache', 'int', '3', '3', '{"min":1,"max":6}',
   'Categories downloaded at the same time by the full download')
on conflict (key) do nothing;
