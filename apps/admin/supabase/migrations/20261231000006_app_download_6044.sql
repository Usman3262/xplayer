-- Website Download page → Android APK 6.0.44 (153) (user 2026-12-31: "upload latest build").
-- GitHub Release v6.0.44 (public asset). Editable in admin → Website → App downloads.
update public.app_downloads
   set version = '6.0.44',
       version_code = 153,
       file_url = 'https://github.com/Usman3262/xplayer/releases/download/v6.0.44/onn-player-6.0.44.apk',
       size_bytes = 125944385,
       sha256 = '862afffdd0a6a99fe97ff7c0ad089f1abcba921d5eaee5228717bc8c294627ea',
       release_notes = $n$Push notifications and an inbox for everyone, a cleaner profile button, a loading screen when a video opens, and gentler, faster panel loading.$n$
 where platform = 'android' and is_primary;
