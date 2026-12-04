-- Skip the automatic re-sync (app back to the foreground) for this long after
-- a full sync finished: every resume re-asked the 3 category lists (≈3 s each
-- time, device log 4 Dec). 0 = always check. Pull-to-refresh ignores it.
insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('cache.resync_gap_min', 'cache', 'int', '30', '30', '{"min":0,"max":1440}',
   'No automatic re-sync this long after a full sync (0 = always)')
on conflict (key) do nothing;
