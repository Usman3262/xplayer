-- First entry on the website's Download page (user 2026-12-31): the Android
-- phone APK 6.0.41 (150), hosted as a GitHub Release asset (public repo).
-- Editable / replaceable in admin → Website → App downloads.
insert into public.app_downloads
  (platform, label, version, version_code, file_url, size_bytes, sha256, min_os, release_notes, is_published, is_primary, sort_order)
select 'android', 'Onn Player for Android', '6.0.41', 150,
       'https://github.com/Usman3262/xplayer/releases/download/v6.0.41/onn-player-6.0.41.apk',
       125882957, 'a4dca99114c704485d4a038813a2a7ed576282e724f4d32c05324d8808d2e601', 'Android 7.0+',
       $n$New look, faster movie start, TV guide with catch-up, downloads, and a clearer message when a panel is busy.$n$,
       true, true, 10
where not exists (select 1 from public.app_downloads where version_code = 150 and platform = 'android');
