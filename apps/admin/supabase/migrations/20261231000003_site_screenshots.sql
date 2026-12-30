-- Real Onn Player screenshots on the website (user 2026-12-31: "use real
-- images"). Taken from the app's demo mode, whose films are openly licensed
-- (Blender Foundation, CC BY) — credited in the block. Files ship with the
-- site (apps/web/public/screens); replaceable in admin → Website.
update public.site_sections
   set image_url = 'https://onnplayer.com/screens/app-home.webp'
 where page = 'home' and kind = 'hero' and image_url is null;

insert into public.site_sections (page, sort_order, kind, eyebrow, title, subtitle, items)
select 'home', 25, 'showcase', 'The app', 'Made for the way you watch.',
       'Home, details and your categories — fast and clean. Screens show openly licensed films © Blender Foundation (CC BY).',
       '[{"image":"https://onnplayer.com/screens/app-home.webp","title":"Home"},
         {"image":"https://onnplayer.com/screens/app-details.webp","title":"Movie details"},
         {"image":"https://onnplayer.com/screens/app-movies.webp","title":"Categories"}]'::jsonb
where not exists (select 1 from public.site_sections where page = 'home' and kind = 'showcase');

update public.site_settings
   set nav = '[{"label":"Features","href":"/#features"},{"label":"The app","href":"/#screens"},{"label":"Panels","href":"/#panels"},{"label":"FAQ","href":"/#faq"},{"label":"Download","href":"/download"}]'::jsonb
 where id = 1 and nav @> '[{"href":"/#devices"}]'::jsonb;
