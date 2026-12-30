-- User 2026-12-31 (from Zeeshan): Downloader app code + support e-mail.
--  site_settings.downloader  {enabled, code, url} — "Install on Fire TV /
--  Android TV": type the code in the AFTVnews Downloader app. Code 1379665
--  (aftv.news/1379665 → https://onnplayer.com/download, checked).
--  contact_email → support@onnplayer.com (Cloudflare Email Routing).
alter table public.site_settings
  add column downloader jsonb not null default '{}'::jsonb check (jsonb_typeof(downloader) = 'object');

update public.site_settings
   set downloader = '{"enabled": true, "code": "1379665", "url": "http://aftv.news/1379665"}'::jsonb,
       contact_email = 'support@onnplayer.com'
 where id = 1;

update public.site_pages
   set body = $md$Need help with the app? Write to **[support@onnplayer.com](mailto:support@onnplayer.com)** or use **Help & Support** inside Onn Player — your message reaches us with the details we need to help.

Onn Player does not sell IPTV subscriptions. For problems with channels or your line, contact your IPTV provider.$md$
 where slug = 'contact';
