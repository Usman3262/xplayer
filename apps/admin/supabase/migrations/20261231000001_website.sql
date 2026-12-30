-- Phase 11 (user 2026-12-31): public website, 100% controlled from the admin.
--  site_settings   one row: status (live / coming_soon / maintenance), brand,
--                  colours, navigation, footer, SEO, coming-soon page, banner
--  site_sections   ordered, switchable blocks of a page (hero, features, …)
--  site_pages      text pages (privacy, terms, contact, …) in Markdown
--  app_downloads   app files / store links for the Download page (and later
--                  the apps' "update available", roadmap 11.3)
--  site_waitlist   coming-soon e-mails (insert only through join_waitlist)
-- Public (anon) reads only what is published; admins need website.read /
-- website.write (checked in the DB). Every admin change is audited.

insert into public.admin_permissions (key, module, description) values
  ('website.read',  'website', 'View the public website content'),
  ('website.write', 'website', 'Edit the public website (content, pages, downloads, status)')
on conflict (key) do nothing;

insert into public.admin_role_permissions (role_id, permission_key)
select r.id, p.key from public.admin_roles r
join public.admin_permissions p on p.key in ('website.read', 'website.write')
where r.key in ('admin', 'content_manager', 'marketing_manager')
on conflict do nothing;

create table public.site_settings (
  id            smallint primary key default 1 check (id = 1),
  status        text not null default 'live' check (status in ('live', 'coming_soon', 'maintenance')),
  site_name     text not null default 'Onn Player' check (char_length(site_name) between 1 and 60),
  tagline       text check (char_length(tagline) <= 160),
  logo_url      text check (logo_url is null or logo_url ~ '^https://'),
  favicon_url   text check (favicon_url is null or favicon_url ~ '^https://'),
  og_image_url  text check (og_image_url is null or og_image_url ~ '^https://'),
  contact_email text check (contact_email is null or contact_email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  theme         jsonb not null default '{}'::jsonb check (jsonb_typeof(theme) = 'object'),
  nav           jsonb not null default '[]'::jsonb check (jsonb_typeof(nav) = 'array'),
  footer        jsonb not null default '{}'::jsonb check (jsonb_typeof(footer) = 'object'),
  socials       jsonb not null default '[]'::jsonb check (jsonb_typeof(socials) = 'array'),
  seo           jsonb not null default '{}'::jsonb check (jsonb_typeof(seo) = 'object'),
  coming_soon   jsonb not null default '{}'::jsonb check (jsonb_typeof(coming_soon) = 'object'),
  announcement  jsonb not null default '{}'::jsonb check (jsonb_typeof(announcement) = 'object'),
  updated_by    uuid references auth.users (id) on delete set null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create table public.site_sections (
  id          uuid primary key default gen_random_uuid(),
  page        text not null default 'home' check (page ~ '^[a-z0-9-]{1,40}$'),
  sort_order  integer not null default 0,
  kind        text not null check (kind in ('hero', 'features', 'panels', 'devices', 'steps', 'showcase', 'stats', 'faq', 'cta', 'text')),
  is_enabled  boolean not null default true,
  eyebrow     text check (char_length(eyebrow) <= 60),
  title       text check (char_length(title) <= 160),
  subtitle    text check (char_length(subtitle) <= 600),
  body        text check (char_length(body) <= 20000),
  image_url   text check (image_url is null or image_url ~ '^https://'),
  cta_label   text check (char_length(cta_label) <= 40),
  cta_href    text check (char_length(cta_href) <= 500),
  cta2_label  text check (char_length(cta2_label) <= 40),
  cta2_href   text check (char_length(cta2_href) <= 500),
  items       jsonb not null default '[]'::jsonb check (jsonb_typeof(items) = 'array' and jsonb_array_length(items) <= 60),
  updated_by  uuid references auth.users (id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index site_sections_page_idx on public.site_sections (page, sort_order) where is_enabled;

create table public.site_pages (
  slug            text primary key check (slug ~ '^[a-z0-9-]{1,60}$'),
  title           text not null check (char_length(title) between 1 and 120),
  body            text not null default '' check (char_length(body) <= 100000),
  seo_title       text check (char_length(seo_title) <= 70),
  seo_description text check (char_length(seo_description) <= 200),
  is_published    boolean not null default true,
  in_footer       boolean not null default true,
  sort_order      integer not null default 0,
  updated_by      uuid references auth.users (id) on delete set null,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create table public.app_downloads (
  id            uuid primary key default gen_random_uuid(),
  platform      text not null check (platform in ('android', 'android_tv', 'ios', 'windows', 'macos', 'web')),
  label         text not null check (char_length(label) between 1 and 60),
  version       text check (char_length(version) <= 30),
  version_code  integer check (version_code > 0),
  file_url      text check (file_url is null or file_url ~ '^https://'),
  store_url     text check (store_url is null or store_url ~ '^https://'),
  size_bytes    bigint check (size_bytes > 0),
  sha256        text check (sha256 is null or sha256 ~ '^[0-9a-f]{64}$'),
  min_os        text check (char_length(min_os) <= 40),
  release_notes text check (char_length(release_notes) <= 4000),
  is_published  boolean not null default false,
  is_primary    boolean not null default false,
  sort_order    integer not null default 0,
  updated_by    uuid references auth.users (id) on delete set null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  check (file_url is not null or store_url is not null)
);
create index app_downloads_published_idx on public.app_downloads (sort_order) where is_published;

create table public.site_waitlist (
  id          bigint generated always as identity primary key,
  email       text not null check (char_length(email) <= 254 and email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  source      text check (char_length(source) <= 40),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create unique index site_waitlist_email_idx on public.site_waitlist (lower(email));

-- updated_at
do $$
declare t text;
begin
  foreach t in array array['site_settings', 'site_sections', 'site_pages', 'app_downloads', 'site_waitlist'] loop
    execute format('create trigger %1$s_set_updated_at before update on public.%1$I
                     for each row execute function public.set_updated_at()', t);
  end loop;
end $$;

-- RLS: public reads what is published; admins read all / write with permission.
alter table public.site_settings enable row level security;
alter table public.site_sections enable row level security;
alter table public.site_pages    enable row level security;
alter table public.app_downloads enable row level security;
alter table public.site_waitlist enable row level security;

create policy site_settings_public on public.site_settings for select to anon, authenticated using (true);
create policy site_sections_public on public.site_sections for select to anon, authenticated
  using (is_enabled or (select public.has_permission('website.read')));
create policy site_pages_public on public.site_pages for select to anon, authenticated
  using (is_published or (select public.has_permission('website.read')));
create policy app_downloads_public on public.app_downloads for select to anon, authenticated
  using (is_published or (select public.has_permission('website.read')));
create policy site_waitlist_admin on public.site_waitlist for select to authenticated
  using ((select public.has_permission('website.read')));

do $$
declare t text;
begin
  foreach t in array array['site_settings', 'site_sections', 'site_pages', 'app_downloads'] loop
    execute format('revoke insert, update, delete on public.%I from anon', t);
    execute format($p$create policy %1$s_insert on public.%1$I for insert to authenticated
                     with check ((select public.has_permission('website.write')))$p$, t);
    execute format($p$create policy %1$s_update on public.%1$I for update to authenticated
                     using ((select public.has_permission('website.write')))
                     with check ((select public.has_permission('website.write')))$p$, t);
    execute format($p$create policy %1$s_delete on public.%1$I for delete to authenticated
                     using ((select public.has_permission('website.write')))$p$, t);
  end loop;
end $$;
revoke all on public.site_waitlist from anon;
revoke insert, update on public.site_waitlist from authenticated;
create policy site_waitlist_delete on public.site_waitlist for delete to authenticated
  using ((select public.has_permission('website.write')));

-- Coming-soon e-mail sign-up: the only way in. Same e-mail twice = no-op.
-- Capped (bots): at most 200 sign-ups in any 10 minutes.
create or replace function public.join_waitlist(p_email text, p_source text default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  e text := lower(trim(coalesce(p_email, '')));
begin
  if char_length(e) > 254 or e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'invalid email' using errcode = '22023';
  end if;
  if (select count(*) from public.site_waitlist where created_at > now() - interval '10 minutes') >= 200 then
    raise exception 'too many sign-ups, try again later' using errcode = 'P0001';
  end if;
  insert into public.site_waitlist (email, source) values (e, left(p_source, 40))
  on conflict ((lower(email))) do nothing;
  return true;
end;
$$;
revoke all on function public.join_waitlist(text, text) from public;
grant execute on function public.join_waitlist(text, text) to anon, authenticated;

-- Website images: the existing public bucket, folder site/ (website.write).
create policy app_assets_site_read on storage.objects for select to authenticated
  using (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'site' and (select public.has_permission('website.read')));
create policy app_assets_site_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'site' and (select public.has_permission('website.write')));
create policy app_assets_site_delete on storage.objects for delete to authenticated
  using (bucket_id = 'app-assets' and (storage.foldername(name))[1] = 'site' and (select public.has_permission('website.write')));

-- Defaults (original Onn Player copy; everything is editable in the admin).
insert into public.site_settings (id, status, site_name, tagline, theme, nav, footer, seo, coming_soon, announcement)
values (1, 'live', 'Onn Player', 'Your panel. Every screen.', $md${"background": "#000000", "surface": "#141414", "surfaceElevated": "#262626", "primary": "#E3121F", "text": "#FFFFFF", "muted": "#A6A6A6", "border": "#2E2E2E"}$md$::jsonb, $md$[{"label": "Features", "href": "/#features"}, {"label": "Panels", "href": "/#panels"}, {"label": "Devices", "href": "/#devices"}, {"label": "FAQ", "href": "/#faq"}, {"label": "Download", "href": "/download"}]$md$::jsonb, $md${"disclaimer": "Onn Player is a media player only. It does not provide, sell or host any channels, films, series or subscriptions. You need your own IPTV service. Movie artwork and data via TMDB; this product is not endorsed or certified by TMDB.", "links": [{"label": "Download", "href": "/download"}, {"label": "Privacy policy", "href": "/privacy"}, {"label": "Terms of use", "href": "/terms"}, {"label": "Contact", "href": "/contact"}]}$md$::jsonb,
        $md${"title": "Onn Player \u2013 IPTV player for Android phones and TV", "description": "Onn Player is a fast, clean IPTV player. Bring your own Xtream, M3U or Stalker/MAC panel and watch live TV, movies and series with a real TV guide and catch-up.", "keywords": ["IPTV player", "Xtream player", "M3U player", "Stalker MAC player", "Android TV IPTV", "EPG", "catch-up TV"]}$md$::jsonb, $md${"title": "Something new is coming", "text": "Onn Player is getting ready. Leave your email and we will tell you the day it launches.", "launch_at": null, "show_countdown": false, "show_waitlist": true}$md$::jsonb, $md${"enabled": false, "text": "", "href": ""}$md$::jsonb);

insert into public.site_sections (page, sort_order, kind, eyebrow, title, subtitle, image_url, cta_label, cta_href, cta2_label, cta2_href, items) values
  ('home', 10, 'hero', $md$IPTV player$md$, $md$Your panel. Every screen.$md$, $md$Connect your Xtream, M3U or Stalker/MAC service and watch live TV, movies and series in a player built for speed.$md$, null, $md$Download for Android$md$, $md$/download$md$, $md$See features$md$, $md$/#features$md$, $md$[]$md$::jsonb),
  ('home', 20, 'features', $md$Features$md$, $md$Everything you need. Nothing you don't.$md$, $md$Built around the way you actually watch.$md$, null, null, null, null, null, $md$[{"icon": "tv", "title": "Live TV with a real guide", "text": "Channel search, favourites and a full EPG. Jump back with catch-up on channels that record."}, {"icon": "film", "title": "Movies & series, beautifully", "text": "Posters, plots and cast for what you browse. Continue watching across your devices."}, {"icon": "download", "title": "Download to watch later", "text": "Save movies on your phone and watch them offline."}, {"icon": "zap", "title": "Fast from the first second", "text": "Your catalog is cached on the device, so Home opens instantly even on big panels."}, {"icon": "shield", "title": "18+ behind a PIN", "text": "Adult categories stay hidden until you unlock them."}, {"icon": "users", "title": "Profiles & sync", "text": "Optional account: favourites, history and settings follow you to every device."}]$md$::jsonb),
  ('home', 30, 'panels', $md$Panels$md$, $md$Bring your own service.$md$, $md$Onn Player does not sell content. Add the IPTV service you already use — the video plays straight from your provider.$md$, null, null, null, null, null, $md$[{"icon": "server", "title": "Xtream Codes", "text": "Server, username and password."}, {"icon": "list", "title": "M3U playlist", "text": "Any M3U / M3U8 link, with EPG."}, {"icon": "router", "title": "Stalker / MAC portal", "text": "Portal address and MAC, like a MAG box."}]$md$::jsonb),
  ('home', 40, 'devices', $md$Devices$md$, $md$One app for phone and TV.$md$, $md$Designed for Android phones and Android TV boxes, with a remote-friendly TV layout.$md$, null, null, null, null, null, $md$[{"icon": "smartphone", "title": "Android phones", "text": "Android 7 and newer."}, {"icon": "monitor", "title": "Android TV", "text": "TV boxes and smart TVs with the remote."}]$md$::jsonb),
  ('home', 50, 'faq', $md$FAQ$md$, $md$Questions, answered.$md$, null, null, null, null, null, null, $md$[{"title": "Does Onn Player include channels?", "text": "No. Onn Player is a player only. You add your own IPTV service (Xtream, M3U or Stalker/MAC)."}, {"title": "Is it free?", "text": "Yes, the app is free to download and use."}, {"title": "Do I need an account?", "text": "No. An account is optional and only syncs your favourites, history and settings."}, {"title": "Where are my panel details stored?", "text": "On your device, in secure storage. They are never readable by us."}, {"title": "Does video go through your servers?", "text": "Never. Playback goes directly from your device to your provider."}, {"title": "Which devices are supported?", "text": "Android phones and Android TV. More platforms are planned."}]$md$::jsonb),
  ('home', 60, 'cta', $md$Download$md$, $md$Start watching in a minute.$md$, $md$Install Onn Player, add your panel, done.$md$, null, $md$Download for Android$md$, $md$/download$md$, null, null, $md$[]$md$::jsonb);

insert into public.site_pages (slug, title, body, seo_title, seo_description, in_footer, sort_order) values
  ('privacy', 'Privacy policy', $md$Onn Player is a media player. It does not sell channels or video. Playback goes from the device to the user's own IPTV provider. Our servers never proxy, store or transcode video.

## What we collect

| Data | When | Why |
|---|---|---|
| Email and password | Optional account | Sign-in and sync |
| Favorites, history, continue watching, settings | Signed-in sync | Same library on another device |
| Random install id | Always | Support, logs, device list. Not a hardware id |
| Device model, platform, app version | Signed-in device check-in; remote logs | Device list and diagnostics |
| Scrubbed diagnostic lines | If remote logs are on | Fix playback / panel errors. No passwords, MACs or stream URLs |
| Support contact + message | User sends Help or a title report | Answer the request. Last 20 scrubbed log lines may be attached |
| Batched opens / plays / errors, including title names and item ids | If the analytics flag is on | Admin totals and Top 10 watch stats |
| Push token | If Firebase is set up and the user allows notifications | Deliver a message |

Panel usernames, passwords, MAC addresses and playlist URLs stay in device secure storage. They are not readable by admin queries.

## What we do not collect

- Video files or stream contents
- The user's IPTV catalog (it stays on the device)
- Precise location
- Contacts, photos, or microphone

## Sharing

- Supabase hosts accounts, config, support and logs
- TMDB is called only by our server, for posters and plot
- Firebase is used only if push is configured
- The IPTV provider sees requests from the user's device

We do not sell personal data. We do not use data for third-party ads. Admin promo images are our own pictures, not an ad SDK.

## Retention

- Raw app logs: a few days (admin setting, default 7)
- Raw analytics events: admin setting (default 14 days); daily totals last longer
- Support tickets: kept until an admin deletes them
- Account data: deleted when the user deletes the account

## Rights

The user can export or delete the account from the app. Guests keep data on the device only.

## Contact

Use Help & Support in the app. A public support email can be set in Admin → Settings (`app.support_email`).$md$, 'Privacy policy – Onn Player', 'What Onn Player collects, why, and what it never collects.', true, 10),
  ('terms', 'Terms of use', $md$Last updated: December 2026.

## What Onn Player is

Onn Player is a media player. It does not sell, host or provide channels, films or series. You connect your own IPTV service (Xtream, M3U playlist or Stalker / MAC portal) and the app plays it directly from that service.

## Your content and your provider

- You are responsible for having the right to watch what your provider offers.
- Your provider decides what is available, its quality and its uptime. We cannot fix or refund a provider's service.
- Panel logins, passwords and MAC addresses stay on your device.

## Accounts

An Onn Player account is optional. It only syncs your favorites, history and settings between devices. You can delete it at any time from the app.

## Fair use

Do not use Onn Player to break the law, to attack or overload a provider, or to resell access to content you do not own.

## No warranty

The app is provided as is. We work hard to keep it reliable, but we do not guarantee that every stream or every provider will work.

## Changes

We may update these terms. The date above shows the latest version.

## Contact

Questions: use Help & Support in the app or the contact address on this website.$md$, 'Terms of use – Onn Player', 'The rules for using the Onn Player app.', true, 20),
  ('contact', 'Contact', $md$Need help with the app? Use **Help & Support** inside Onn Player — your message reaches us with the details we need to help.\n\nOnn Player does not sell IPTV subscriptions. For problems with channels or your line, contact your IPTV provider.$md$, 'Contact – Onn Player', 'How to reach the Onn Player team.', true, 30);

-- Audit every admin change from now on (after the defaults on purpose).
do $$
declare t text;
begin
  foreach t in array array['site_settings', 'site_sections', 'site_pages', 'app_downloads'] loop
    execute format('create trigger %1$s_audit after insert or update or delete on public.%1$I
                     for each row execute function public.audit_row_change()', t);
  end loop;
end $$;
