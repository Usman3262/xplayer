-- 13.5 / 13.7 (2026-12-30) · Onn Player redesign + Home banner trailers.
--  home.hero_trailer          movie trailer (YouTube, muted, no controls) fades in
--                             over the Home banner image; off = still image only.
--  home.hero_trailer_delay_s  seconds the still image shows before the trailer.
-- Also a ready-made "Onn Player" theme (black / red, the new phone design).
-- It is NOT activated here: an admin turns it on in Customization → Theme
-- and publishes (the live theme stays as the admin left it).
insert into public.app_settings (key, category, value_type, value, default_value, validation, description) values
  ('home.hero_trailer', 'home', 'bool', 'true', 'true', '{}',
   'Play the movie trailer (muted) in the Home banner'),
  ('home.hero_trailer_delay_s', 'home', 'int', '2', '2', '{"min":0,"max":15}',
   'Show the banner image this long before the trailer starts')
on conflict (key) do nothing;

insert into public.app_themes (name, tokens, is_active)
select 'Onn Player (black & red)',
       '{"background":"#000000","surface":"#141414","surfaceElevated":"#262626","primary":"#E3121F","primaryDim":"#A50E17","secondary":"#5C0A10","gold":"#F5C518","live":"#FF3B30","success":"#22C55E","textPrimary":"#FFFFFF","textSecondary":"#A6A6A6","border":"#2E2E2E","danger":"#FF6B6B"}'::jsonb,
       false
where not exists (select 1 from public.app_themes where name = 'Onn Player (black & red)');
