# Onn Player privacy policy (store / website text)

Last updated: December 2026. In-app copy lives in `packages/design_system/lib/src/legal/app_legal_copy.dart`. Keep both in step.

Onn Player is a media player. It does not sell channels or video. Playback goes from the device to the user's own IPTV provider. Our servers never proxy, store or transcode video.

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

E-mail **support@onnplayer.com** or use Help & Support in the app. To delete your account, see https://onnplayer.com/delete-account.
