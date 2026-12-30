# XPlayer — roadmap & progress (read first, update last)

How to use: work on the **first unchecked step** (`[ ]`). When a step is finished,
tick it, write *how it was tested*, and move the "▶ NEXT" marker. Status words:
implemented / tested (how) / verified on device / untested.

Spec: `new-platform.md` · Rules: `CLAUDE.md` · App "where to change": `XPLAYER_CHECKLIST.md`
· Provider protocol notes: `docs/PROVIDER_PROTOCOLS.md`

---

## ▶ NEXT
**Status 2026-12-30.** Phase 13: 13.1–13.4 implemented; 13.5–13.8 first pass implemented (design, logo, trailers, admin card). Nothing verified on a device. Onn theme is live (config v52). Left: phone test of 6.0.38 on a device.

**Status 2026-12-24.** 9.1–9.5 and 10.1–10.6 implemented. **9.2 = manual grants only**. Next unchecked: **11.1 website**. Domain `onnplayer.com` is on Cloudflare; admin is live at https://admin.onnplayer.com. Open Phase 3 leftovers: 3.2b, 3.11, 3.12, 3.13.
Phone Live TV 18+ + channel search and the **Onn Player** display name are implemented. Phone APK **6.0.37+146** built and signed with the local debug certificate; not installed on a device yet. Logo unchanged.
10.6 texts and version-bump flow are in the repo. Release signing still waits on your keystore. Store screenshots wait on a real phone/TV build. Low-end TV performance waits until TV work resumes.
Production admin Support, Providers, Health and Settings were checked. Phone Help & Support needs a new phone build.
Production admin: https://xplayer-sigma.vercel.app (Vercel auto-deploys `main`). Phone plan / promo /
coupon / analytics UI needs a new phone build. TV wiring waits (TV still paused).
Turning the `ads`, `coupons` or `analytics` flag off needs a config publish for the apps (the server
stops analytics ingest as soon as the flag is off).
Open in Phase 3: 3.2b overrides UI, 3.11 draft→preview, 3.12 reference-panel picker, 3.13 sports API.
**Phases 8–12 planned 2026-11-19 (user: "work on all other phases").** Done: 8.1, 8.2, 8.3. Next: 8.4
profiles → 8.5 account deletion/export → 8.6 Settings rows → Phase 9 (payments decision pending) →
10 → 11 website (domain pending) → 12 admin UI. Older note below.
**Phase 7 (phone) implemented, unit-tested — not yet verified on a device.** Next: the user rebuilds,
plays a movie / episode / channel from each panel type and says "check logs" → verify `[PLAY] panel:`
lines (link ready / playing / failed kind), `[HOME]`, Live guide. Then Phase 8 (accounts & devices on
Supabase: cloud sync of favorites/history, devices/sessions — replaces the old-server Settings rows).
**TV still paused by the user** (TV versions of Phase 7 wait).

## Waiting on you
- [ ] **Build PC: create `env/app.json`** (same content as on this PC, or `env/app.example.json` filled
  in). It's git-ignored, so it isn't on the PC where you run `flutter run`. Then a plain
  `flutter run -d le2115` has accounts + admin config. Check the log for `[BACKEND] ready`.
- [ ] **Disk space: C: has ~1.1 GB free.** Needed: `npm install` in `apps/admin` (typecheck/lint the
  new Users page), Android SDK later. Flutter build caches (`apps/*/build`, `packages/*/build`) ≈550 MB
  can be deleted safely if you want (they are rebuilt).
- [ ] **Supabase emails:** confirmation is ON and the built-in sender allows only a few emails per hour.
  For real users: set custom SMTP (Dashboard → Auth → SMTP) — or turn "Confirm email" off while testing.
  Also set **Site URL** (Auth → URL configuration) to the admin site, so the confirm link doesn't land on
  localhost.
- [ ] **Android build setup on this PC** (to run on your phone/TV): free ~10 GB, install Android Studio
  (SDK + adb), then I enable Android in Flutter, set the SDK path, fix `JAVA_HOME`, accept licences,
  build + install. Allow "USB debugging" on the phone when asked.
  Meanwhile: **browser preview** works — `cd apps/mobile; flutter run -d chrome --web-port 5555
  --dart-define-from-file=../../env/app.json`, then F12 → Ctrl+Shift+M (phone size). Screens only; IPTV
  video won't play in a browser (http streams). `apps/mobile/web/` exists only for this preview.
- [x] `TMDB_API_KEY` set as a Supabase secret (done by you; metadata-tmdb verified live).
- [ ] **Neo blocked this PC's IP (403 on everything) on 2026-11-15** after my repeated get.php + full pulls — check Neo on mobile data; usually lifts by itself. **Trial line** (`env/test_panels.json`) expires 2026-11-15 17:37 UTC.
- [ ] **Neo test account expires 2026-11-21** (seen in the live test) — renew or give a new one for later live tests.
- [x] **Firebase for push (8.8)** — done 2026-12-31 for Android (project `onnplayer-192fa`); iOS still needs steps 1, 2, 4:
  1. console.firebase.google.com → new project → add an **Android app** (package = `APP_ID` in
     `app.config`) and, for iPhone, an **iOS app** (bundle id from Xcode).
  2. From each app's settings copy the public ids into `env/app.json` (git-ignored):
     `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID` (project number), `FIREBASE_ANDROID_APP_ID`,
     `FIREBASE_ANDROID_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_BUNDLE_ID`
     (see `env/app.example.json`). No `google-services.json` needed.
  3. Project settings → Service accounts → **Generate new private key** → in Supabase dashboard →
     Edge Functions → Secrets add `FCM_SERVICE_ACCOUNT` = the whole JSON. Never in git or chat.
  4. iPhone only (on the Mac): Firebase → Cloud Messaging → upload an **APNs key** (.p8 from
     developer.apple.com); Xcode → Runner → Signing & Capabilities → add **Push Notifications** and
     **Background Modes → Remote notifications**; build with `--dart-define-from-file=../../env/app.json`
     (the env file is copied into the app only by the Android build).
  5. Rebuild the phone app, open it once, then admin → Notifications → Send now to yourself.
- [ ] **Sports API**: which provider? (e.g. API-Football / football-data.org / TheSportsDB)
  — needed at step 3.9; key goes in Supabase secrets.
- [x] Super admin created by you (2026-11-15). Secret key added to `.env.local`. Root `supabase/` folder deleted.
- [ ] **Release keystore (10.6):** put `apps/mobile/android/key.properties` and `apps/tv/android/key.properties` (and the `.jks` files). Until then release APKs use the debug key. Do not paste passwords into chat or git. See `docs/RELEASE.md`.
- [ ] **Store screenshots (10.6):** capture the six screens listed in `docs/STORE_LISTING.md` from a real phone (and TV later). Hide panel hostnames, usernames and stream URLs.
- [x] **Domain `onnplayer.com`:** Hostinger registrar, Cloudflare DNS (`brit` / `jason.ns.cloudflare.com`). Admin: https://admin.onnplayer.com → Vercel project `xplayer`. Apex/`www` stay free for the Phase 11 website.

## Answers received (2026-11-14)
- Q1 Supabase: hosted project `phkqmojtdyaohiixakvv` (free tier). CLI linked from `apps/admin`.
- Q2 Admin in this repo at `apps/admin`, self-contained like its own repo; **all Supabase
  files (migrations, functions, seed, tests) live in `apps/admin/supabase/`**.
- Q3 TMDB key → you add it as a Supabase secret.
- Q4 Name stays **XPlayer**. (Superseded 2026-12-24.)
- Q4b (2026-12-24) Display name is **Onn Player**. App ID changed to **`com.onnplayer.app`** on 2026-12-31 (user, before the first Play upload).
- Q5 Build FCM push but **disabled by a feature flag** in admin; in-app inbox for now.
- Q6 Sports (matches & lineups) from an **external API** (provider to choose).

## Decisions made (defaults — change any time)
- **D22 Catalog stays on the phone (user 2026-11-19, A1):** titles go to our server (metadata-tmdb) only
  for Home rails and an opened details page; category lists, search and "related" use the panel's own
  artwork + what is already cached (admin `content.metadata_in_lists`, default off). Watch history stays
  on the phone until Phase 8. The ~3,500 global titles already resolved are kept (user didn't ask to
  delete; shared cache).
- **D23 Refresh policy (D1):** saved copy always shown first; movies/series refresh after 24 h
  (`cache.catalog_ttl_hours`), live after 6 h (`cache.live_ttl_hours`); refresh button pauses 5 min after a
  successful refresh (`cache.refresh_cooldown_min`). "Write only changed titles" not done — one
  transaction per list first, measure, then decide.
- **D24 Stalker = page by page (C1):** page 1 (14 titles) when a row shows, next pages on scroll, never a
  whole-category crawl; position kept across restarts (`<scope>:pages` in sync_state).
- **D25 Panel protection (E):** HTTP 429 → that host paused 60 s (or Retry-After, 5–600 s); 403 → 5 min;
  login checks still allowed and a good one lifts a 403 pause.
- **D20 Search without an FTS index:** LIKE per word over the device catalog — 130k titles: 0–11 ms
  with hits, 43 ms worst case (no hit) on the PC; a full-text index would need a DB migration on every
  phone. Revisit if a low-end TV box measures slow.
- **D21 Sports ids:** Supabase UUIDs → stable 31-bit numbers (FNV-1a) for the existing match screens.
- **D19 Adult (18+) PIN source:** Stalker/MAG portals → the panel account's parental PIN
  (`parent_password` from the portal profile), exactly like a MAG box. Xtream/M3U → the Xtream API does
  not share the panel's PIN (checked: not in `user_info`; players like TiviMate/Smarters keep their
  own), so the user creates an XPlayer adult PIN on first use (salted SHA-256 on the device; cleared
  by device sign-out). 18+ = panel flag (Xtream `is_adult`, Stalker `censored`) or a whole-word keyword
  in the category name (admin list). Hidden everywhere by default; unlock lasts 30 min or until the app
  goes to the background; 5 wrong PINs ⇒ 1 min wait.
- **D18 Panel form texts:** field labels are the app's own (AppCopy, EN/AR); the admin config controls
  which panel types show, their order, title, description, help text, icon and field placeholders.
| # | Decision | Why |
|---|---|---|
| D1 | Admin = **Next.js** (App Router, TS, Tailwind, shadcn/ui) in `apps/admin` | User request; React-based so spec still holds |
| D2 | Backend = **Supabase only** (no Node/Python server) | Spec §1, §29 |
| D3 | Keep current player engine **media_kit (mpv)** for now; revisit ExoPlayer/AVPlayer later | Already tuned for IPTV (ts/hls/mkv); spec's engines are a later option |
| D4 | Local cache = **Drift (SQLite)** | Spec §2.2; good for big catalogs + search |
| D5 | Provider adapters map into the **existing domain entities** so current screens keep working | "Don't change core architecture" |
| D6 | App config delivered as **one versioned JSON** from RPC `get_app_config(platform, app_version)`; cached on device; Realtime only on the version row | Fast start, few reads |
| D7 | TMDB only via Edge Function `metadata-tmdb`, cached in global catalog | Key stays secret; one fetch serves all users |
| D8 | Login **optional** by default (`auth.mode`: optional/required/disabled from admin) | User request |
| D9 | First screen after splash = **Choose your panel** (types from admin config) | User request |
| D11 | npm (no pnpm installed); no Docker → no local Supabase, migrations pushed to the hosted project | Tools on this PC |
| D12 | Next.js 16.4 with Cache Components + Partial Prefetching; session reads inside `<Suspense>` | Next 16 defaults |
| D13 | **Rails/Top 10 from the user's panel** (provider_added / provider_rating / provider_category / manual picks by panel id / random / watch_stats) — never TMDB lists | User decision 2026-11-15 |
| D14 | **No bulk import of panel catalogs** (Neo ≈ 60k movies + 70k series): app caches the panel catalog locally; TMDB metadata fetched on demand (visible/opened titles, batched ≤25, tmdb id first) and cached once for all users | User decision 2026-11-15; cost + speed |
| D15 | **Default theme black & red** (apps + admin), still changeable from admin; admin layout follows the user's reference dashboard (screenshot 2026-11-15; Figma links not readable by the connected Figma account) | User decision 2026-11-15 |
| D16 | Vercel functions pinned to **Tokyo `hnd1`** (Supabase region ap-northeast-1); auth = local JWT verification (`getClaims`) + one `admin_session()` DB call per request | Speed: was 5–6 trans-Pacific round trips per page |
| D17 | **Keep the current app UI design + architecture**; admin changes colours, flags, texts/images, rails, settings only. Flow: choose panel → credentials → Connect → home; account creation **optional, offered after connecting** (sync favorites/history/progress/settings) | User decision 2026-11-15 |
| D10 | Provider credentials on device in secure storage; cloud sync of them only encrypted + opt-in | Spec §15.4 |
| D26 | Default **Free** plan keeps today's limits (5 devices / 5 profiles / 5 panels) and does not turn features off. Example Basic / Premium / VIP plans are seeded with the spec limits; admin can edit. Only a manual admin grant changes someone's plan | Avoid locking existing accounts when 9.1 landed |
| D27 | **Payments = manual only for now** (user, 2026-12-23). No Google Play Billing, Stripe, or in-app checkout. Plans change only when an admin grants / extends / revokes them in Subscriptions | User does not want in-app payment yet |
| D28 | **9.3 = own promo images only** (no ad SDK, no splash / interstitial). Slots: existing home hero carousel (`home_banner`) and a poster rail under it (`home_rail`). Ads go live via `get_ads` with no publish. Frequency cap is counted on the device (max shows per day). Impression analytics stay in Phase 10 | Roadmap + D17: keep the current home layout |
| D29 | **9.4 coupons grant a plan; they are not checkout.** A signed-in account redeems a code for N days. Same active plan extends; a different active plan is refused (admin grant still switches plans). Referral codes are optional and off until admin turns them on. One personal referral code per account | Payments stay manual (D27) |
| D30 | **10.1 analytics = batched aggregates, no stream URLs.** Apps send app open / play / error. Admin flag `analytics` (server stops ingest immediately; apps pick the flag up on the next config publish). Watch-stat Top 10 matches titles to the user's panel and falls back to newest if empty | Roadmap 10.1 + no credentials in logs |
| D31 | **New phone design (user 2026-12-30) replaces D17 "keep the current UI"** for the Android phone. Reference image: black/red, rounded cards, bottom bar. TV keeps its UI for now. Colours stay in `AppThemeConfig` tokens (admin-controlled) | User asked for a complete redesign |
| D32 | **Banner trailers = YouTube embed, minimal chrome** (no controls, muted, looping, cropped to the hero). YouTube's terms do not allow removing its attribution entirely, so the small mark it shows on tap/pause stays. Trailer key from TMDB metadata (server-side) | User request + YouTube API terms |
| D33 | **Downloads straight from the panel** (no grant server). HLS → one `.ts` file. No download quota until an admin control exists | Old server retired; video never through our backend |

---

## Phase 0 — Planning ✅
- [x] 0.1 Read full spec `new-platform.md` and `neo-channel-tester.html` (Neo = Xtream
  Codes panel: `player_api.php`, live `.ts`, VOD/series by container extension).
- [x] 0.2 Research Xtream / M3U / Stalker-MAC protocols → `docs/PROVIDER_PROTOCOLS.md`.
- [x] 0.3 Research admin design + Next.js/Supabase security practices (notes in §Research).
- [x] 0.4 New `CLAUDE.md` rules (no hard-code, security, performance, admin, DB, quality gates).
- [x] 0.5 This roadmap + feature → admin map + old-backend → new-source map.
- [x] 0.6 `neo-channel-tester.html` added to `.gitignore` (contains real credentials).

## Phase 1 — Foundation (Supabase + admin skeleton)
- [x] 1.1 Scaffold `apps/admin` (Next.js 16.4, React 19.3, TS strict, Tailwind 4, shadcn/ui,
  ESLint, npm) + `apps/admin/supabase` (`supabase init`, link moved here, `migration list`
  works against the hosted project). Env: `.env.example` (tracked), `.env.local` (ignored,
  URL + publishable key). Supabase clients: browser, server (per request, RLS), admin
  (service role, `server-only`), `proxy.ts` session refresh + optimistic redirect to `/login`.
  Scripts: `typecheck`, `db:push`, `db:types`. Placeholder `/` and `/login`.
  *Tested:* lint ✓, typecheck ✓, `next build` ✓, `next start` smoke: `/` → 307 `/login?next=/`,
  `/login` → 200. No real sign-in yet (step 2.1).
- [x] 1.2 Migration 001 `20261114000001_identity_rbac.sql` — `profiles` (auto-created per auth
  user, guest flag, admin-only status), `admin_permissions` (28 keys), `admin_roles` (7 system
  roles + permission sets), `admin_role_permissions`, `admin_user_roles`, `has_permission()`,
  `is_admin()`, `my_permissions()`, append-only `audit_logs` + `log_audit()`,
  `bootstrap_super_admin()` (one-time, not callable over the API). RLS on all 6 tables;
  users can only edit their own harmless profile columns.
  *Tested:* `supabase db push` applied to the hosted project; `supabase db lint` no errors;
  live REST checks as anonymous: all 5 tables and all 5 RPCs → 42501 permission denied.
  pgTAP file `supabase/tests/001_identity_rbac_test.sql` written (12 checks) but **not run**
  (needs Docker). Signed-in checks pending a real admin user (step 2.1).
- [x] 1.3 Migration 002 `20261115000001_app_config.sql` — `app_settings` (typed + validated:
  bool/int/number/enum/color/url/string_list, min/max/options; 22 defaults incl. `auth.mode=optional`),
  `feature_flags` (25, platform/version/schedule; `push_notifications` **off**), `feature_overrides`
  (user/country/plan), `app_versions` (min/recommended per platform), `maintenance_windows`,
  `onboarding_panel_types` (xtream, m3u, stalker + form field definitions), `app_themes`
  (tokens = Flutter `AppThemeConfig`), `config_versions` (published snapshots).
  Functions: `publish_app_config(notes)` (needs `customization.publish`, audited),
  `get_app_config(platform, app_version, known_version)` (anon OK; returns evaluated flags,
  settings, version policy, active maintenance, onboarding list, theme; `{"unchanged":true}`
  when the app already has the version), `version_cmp()`, generic `audit_row_change()`
  trigger on all 7 config tables. Initial version 1 published.
  *Tested (live, as anonymous app):* config v1 returned (≈3 KB, 22 settings, 25 flags, 3 panel
  types, theme); known version → `unchanged`; bad platform → error; direct table reads and
  `publish_app_config` → 42501. *Not tested yet:* admin writes + setting validation +
  overrides (need a signed-in admin — step 2.1). Types regenerated.
- [x] 1.4 Migration 003 `20261115000002_home_builder.sql` — `home_sections` (17 types incl.
  hero_banners, continue_watching, top10, new_releases, recently_added, trending, popular,
  live_now, matches_live/upcoming, recommended, category, genre, collection, custom; sources
  auto / manual / random / tmdb_trending / tmdb_popular / tmdb_top_rated / provider_category;
  layouts rail/wide_rail/grid/hero/ranked/circles/cards; platform + country + login + schedule
  targeting), `home_section_items` (portable refs: TMDB id or title match, overrides),
  `banners` (phone + TV images, CTA, action content/category/screen/url), `top10_lists` +
  `top10_items`. Home is part of the published snapshot; `get_app_config` gained `p_country`
  and returns filtered `home`. 10 default sections (today's rails) + empty "Top 10 this week"
  list (filled by TMDB in 1.7). Published as config v2. Audit triggers on all 5 tables.
  *Tested (live, anonymous TV app):* v2 returns 10 sections in order, 0 banners, 1 top-10 list
  (≈5.8 KB); known version → `unchanged`; direct table reads → 42501. Types regenerated,
  `tsc` clean. *Not tested:* targeting by country/login/schedule (no such rows yet).
- [x] 1.5 Migration 004 `20261115000003_global_catalog.sql` — `global_movies`, `global_series`,
  `global_seasons`, `global_episodes`, `global_channels` (aliases, EPG id, quality), `genres`,
  `movie_genres`, `series_genres`, `countries`, `languages`. TMDB/IMDb ids, artwork paths,
  trailer key, rating, popularity, credits JSON, `locked_fields` (admin-edited fields are never
  overwritten by TMDB refresh), `is_published`, `metadata_source`. Trigram + popularity/date
  indexes. RLS: anon/signed-in read published rows; `catalog.write` to edit; service role for
  the TMDB job. RPC `search_catalog(q, kinds, max_results)` (typo-tolerant, ≤50). Audit trigger
  now skips non-user writes (migrations / service jobs) so TMDB syncs don't flood the log.
  *Tested (live):* service-key insert of a sample movie → generated year/title_norm OK; anon
  search "intersteler" → Interstellar (score 0.56); anon read OK; anon insert → 42501; sample
  deleted. Types regenerated. *Not tested:* unpublished rows hidden from anon, admin edits.
- [x] 1.6 Migration 005 `20261115000004_sports.sql` — `sports_competitions`, `sports_teams`,
  `sports_matches` (status/minute/score, featured, hidden), `sports_lineups` (players JSON),
  `sports_events`, `sports_standings`, `sports_match_channels` (global channel and/or name match
  for the user's panel), `sports_sync_state` (server only). Every synced row keeps
  `external_source/external_id` → any sports API can fill it. RPCs for apps:
  `get_matches(window live|upcoming|recent|today|all, competition, featured_only, limit)` and
  `get_match(id)` (match + lineups + events + channels, external ids stripped). RLS: apps read
  visible data; `sports.write` edits; audit on all tables.
  *Tested (live, sample data via service key, then deleted):* anon live list shows the match
  with score/minute/has_channels; match page returns lineup, goal event, channel; hiding the
  match → page `null` and lineups hidden for anon; anon insert → 42501. Types regenerated.
- [x] 1.7 Edge Function `metadata-tmdb` (`supabase/functions/metadata-tmdb/`: tmdb.ts client
  with retry/429, titles.ts cleaner + strict matcher, catalog.ts writers, index.ts router) +
  migration 006 `20261115000005_metadata_support.sql` (`metadata_misses`, `metadata_lists`,
  `metadata_sync_state`, settings `metadata.image_base_url/poster_size/backdrop_size/language/
  miss_retry_days`). Actions: `resolve` (apps, ≤25 items: tmdb id or messy panel title →
  catalog row; DB first, then TMDB; strict title+year match; misses cached 7 days), `season`
  (episodes, cached 7 days), `refresh` (admin), `lists` (admin/cron: trending/popular/top-rated
  for movies+series → `metadata_lists`, fetch missing titles, Top 10 from trending, republish
  config if Top 10 changed). Never overwrites `locked_fields`. `verify_jwt=false`; admin =
  user with `catalog.write` or the service/secret key. Deployed with `--use-api`.
  *Tested (live):* "EN - Interstellar (2014) 4K HEVC" → Interstellar 2014 (poster + trailer);
  "|EN| Breaking Bad" → series 2008; tmdb 27205 → Inception; nonsense title → null; repeat
  call 0.7 s (cached); season 1 of Breaking Bad → 7 episodes; anon `lists` → 401;
  `lists` with secret key → 6 lists × 20, 106 titles synced, Top 10 filled, config v4.
  *Not tested:* admin-user JWT path (needs admin login, step 2.1).
  **Revised same day (user decision D13/D14):** removed the TMDB `lists` job and the
  `metadata_lists` table; Top 10/rails no longer use TMDB. Migrations 007–009
  (`…06_provider_sources`, `…07_banner_action_check`, `…08_panel_rails`): section sources are now
  auto / provider_added / provider_rating / provider_category / manual / random / watch_stats;
  Top 10 sources manual / provider_added / provider_rating / watch_stats (+ `params`); old TMDB
  Top 10 items deleted; `panel_item_id` + `panel_key` on section items, Top 10 items and banners
  (admin picks from a reference panel). Config v6 published.
  *Tested (live):* TMDB source rejected (23514); bad banner action rejected; content banner
  needs a ref and accepts a panel id; `lists` → unknown action; `resolve` tmdb 550 → Fight Club;
  config v6 shows Top 10 = provider_rating, new/recent rails = provider_added.
  Note: the ~109 titles pre-fetched by the old lists job stay in the catalog as harmless cache.
- [x] 1.8 DB contract. TS: `npm run db:types` → `apps/admin/src/lib/supabase/database.types.ts`
  (regenerate after every migration). Dart (`packages/data/lib/src/backend/`, exported from
  `data.dart`): `RemoteConfig` (settings typed getters, flags `isEnabled`, `authMode`,
  `VersionPolicy.check`, `MaintenanceNotice`, `PanelType`/`PanelField`, theme tokens, raw JSON
  for caching), `HomeLayout`/`HomeSection`/`ContentRef`/`HomeBanner`/`Top10List` (panel sources,
  panel ids), `FixtureSummary`/`FixtureDetail` (+ lineups, events, channels), `CatalogSearchHit`,
  `TitleMetadata` + `MetadataQuery` (≤25, tmdb id first), `EpisodeMetadata`, `ArtworkUrls`
  (from `metadata.*` settings), `compareAppVersion`. All lenient: bad/unknown fields dropped,
  unknown section types skipped, never throws. Names chosen to avoid clashes with old
  `AppConfig`/sports classes. No TMDB cron (metadata on demand).
  *Tested:* 12 unit tests incl. a **real** `get_app_config` reply (fixture
  `test/fixtures/app_config_tv.json`, v6) — all pass; `flutter analyze` on data lib clean;
  mobile/tv/design_system analyze: no errors (existing infos only).
  **Phase 1 complete.**

## Phase 2 — Admin panel base
- [x] 2.1 Admin sign-in: `/login` (shadcn card, email + password, server action `signIn` with
  zod, same error for wrong email/password, non-admins signed out again, safe `next` redirect),
  `signOut`, `/forbidden`. `src/lib/auth.ts`: `getAdmin()` (verified `getUser` + DB
  `my_permissions()`, cached per request), `requireAdmin()`, `requirePermission(perm)`,
  `actionGuard(perm)` for server actions, `safeNext()` (blocks open redirects).
  Live RLS script `supabase/tests/live_rls_check.py` (temporary plain + content-manager users).
  *Tested:* `tsc` + eslint clean; dev server: `/login` renders form, `/` and `/forbidden` → 307
  to login when signed out; **20/20 live signed-in checks pass** (plain user: no perms, own
  profile only, can't change status / self-promote / read config / publish / write audit;
  content manager: setting max + enum validation, valid save records `updated_by`, publish →
  apps see new value, no audit read, audit rows written, can't create roles; restored + temp
  users deleted). *Not tested:* signing in through the browser UI with your account — please try.
- [x] 2.1b + 2.5 My account + admin 2FA. DB (migration 015): `has_permission()` now requires an
  **aal2** session when the admin has a verified authenticator (DB-level, so a stolen password
  alone gets nothing); setting `admin.require_two_factor` (server-side, default off);
  `admin_security_state()`. App: `getAdminGate()` (signed_out / not_admin / mfa_required /
  setup_2fa / ok) → `requireAdmin({next, allowWithout2fa})`, `actionGuard` refuses until the code
  is entered or 2FA is set up when required; sign-in sends 2FA admins to `/login/mfa` (6-digit
  code, "use a different account"); `/account`: set up 2FA (QR + manual key + code, cleans stale
  pending factors, turn off unless required), change password (current password verified with a
  throw-away client, ≥12 chars, audited `change_password`); "My account" in the profile menu.
  *Tested:* tsc + eslint clean; `supabase/tests/live_mfa_check.py` **10/10** (enroll + verify with
  computed TOTP; aal1 session → no permissions, aal2 → granted; fresh password-only sign-in denied;
  wrong code rejected); renders: `/account` (setup + password forms), `?setup=2fa` banner,
  `/login/mfa`; dev log 0 errors. Run Python checks with `PYTHONIOENCODING=utf-8` on Windows.
  *Not tested:* scanning the QR in a real app + the password change through the browser (please
  try); the `require_two_factor` redirect (turning it on would also affect your real account).
  **Recommended for you:** set up 2FA in My account, then turn on `admin.require_two_factor`
  (settings UI comes in Phase 3; meanwhile SQL: `update app_settings set value='true' where key='admin.require_two_factor';`).
- [x] 2.2 Admin layout + dashboard, styled after the user's reference (Payd-style dashboard:
  plain sidebar with collapsible groups, big search pill, bell, profile chip, greeting line +
  headline, very rounded cards, bar chart, donut, coloured mini-bars with legend, right rail with
  tabs + message cards) in **black & red**. Files: `src/config/nav.ts` (all 23 modules + permission,
  `ready` flag → "soon"), `components/layout/{app-sidebar,nav-search,user-menu,page-header}.tsx`,
  `components/states.tsx` (Empty/Error/Skeleton), `components/dashboard/rail.tsx`,
  `app/(dashboard)/{layout,page}.tsx`, `lib/dashboard-types.ts`; Toaster + TooltipProvider in root.
  DB: `admin_dashboard_stats()` (one call, `dashboard.read`, aggregates only, activity only with
  `audit.read`; migrations 010 + 012 weekly sign-ups). `getAdmin()` now calls `connection()`
  (fixes Next 16 "Date.now during prerender"). `use-mobile` hook rewritten with
  `useSyncExternalStore` (lint). `NEXT_PUBLIC_APP_NAME` env (no hard-coded brand).
  *Tested:* tsc + eslint clean; dev server: `/` → 307 signed out, `/login` 200, logo 200;
  **signed-in render** via `scripts/render_check.py` (temporary admin, deleted after): 200, greeting,
  chart, donut, catalog card, sidebar groups, "soon" items, activity tab present; dev log 0 errors.
  *Not tested:* how it looks in your browser (please check), mobile widths.
  *Moved to 2.3:* DataTable. *Later steps:* form kit + image upload (with the first forms, Phase 3).
- [x] 2.3 Audit log viewer `/audit` + shared table kit. DB (migration 013):
  `admin_audit_logs(limit, offset, action, entity, q, since)` (needs `audit.read`, returns actor
  email, filters, cap 101 rows) + `admin_audit_entities()`. Kit: `lib/table-params.ts` (URL state:
  page/size/q/filters, `withParams`, `sinceDaysIso`), `components/data-table/data-table.tsx`
  (server-rendered, exact total **or** cheap "has next page" via limit+1, empty state, pager),
  `components/data-table/toolbar.tsx` (debounced search + select filters in the URL, Clear).
  Page: When / Who / Action badge / What / Changes (field-level before → after diff, expandable;
  created/deleted/published summaries). Nav item enabled. Writes are audited by DB triggers +
  `log_audit()` (no app code needed).
  `scripts/render_check.py <path> <role> [texts…]` now generic (temp admin with any role).
  *Tested:* tsc + eslint clean; dev renders as temporary admins (all deleted): admin `/audit` 200
  with rows + diffs; `?action=publish` shows only publishes; `?page=2` pager; **content manager →
  redirect to /forbidden and no audit rows in the HTML**; dev log 0 errors.
  Note: Git Bash rewrites `/paths` in args → run scripts with `MSYS_NO_PATHCONV=1`.
- [x] 2.4 Admins & roles `/admins`. DB (migration 014): `admin_list_admins()`, `admin_set_role()`
  (one role per admin), `admin_set_active()`, `admin_remove()`, `admin_find_user()`; rules in the
  DB: can't change/deactivate/remove yourself, never remove/deactivate/demote the **last active
  super admin**; audit triggers on `admin_user_roles`, `admin_roles`, `admin_role_permissions`
  (audit entity id now also reads `user_id`). Server actions (`actions.ts`: zod + `actionGuard`
  + DB permission): add admin by email (existing account → role; new email → account created,
  **temporary password shown once**, `create_account` audited), change role, activate/deactivate,
  remove. UI: admins table (avatar, "(you)", role select, status, last sign-in, actions with
  confirm + toasts), Add-admin dialog with copy button, role cards with permissions by module.
  *Tested:* tsc + eslint clean; `supabase/tests/live_admin_mgmt_check.py` **13/13 pass** (find
  by email, one role, unknown role, no self-change/deactivate, content manager/anon refused,
  remove, audited); renders: super admin sees Add + controls, `admin` role sees list read-only,
  content manager → /forbidden; dev log 0 errors.
  *Not tested:* last-super-admin rule live (can't be triggered safely while your account is a
  super admin — logic reviewed); clicking the buttons in a browser (server actions run the same
  DB functions that were tested).

## Phase 3 — Admin "App Customization" tab
- [x] 3.0 Customization basics. DB (migration 017): `admin_config_status()` (live version vs draft,
  `changed` parts: settings/flags/versions/maintenance/onboarding/theme/home, `can_publish`);
  `publish_app_config()` now refuses empty publishes ("Nothing to publish") and trims notes; Storage
  bucket **`app-assets`** (public read, write = `customization.write`, PNG/JPG/WebP only — no SVG,
  2 MB max). Admin: `customization/layout.tsx` shows the **publish bar** on every customization page
  (green "Apps are up to date" / red "Unpublished changes: …", Publish dialog with note);
  `components/customization/image-upload.tsx` (browser → Storage, preview, remove);
  `lib/db-errors.ts` (safe messages); shadcn switch + textarea. Test helpers:
  `supabase/tests/_live.py` (temp users with role + TOTP aal2).
  *Tested:* `live_customization_check.py` **16/16** (status for CM, denied for analyst; toggle → dirty
  'flags'; analyst edit = 0 rows; bad platform rejected; toggle back → clean; empty publish refused;
  upload PNG + public read; analyst/plain/anon upload refused; SVG and >2 MB refused; delete).
- [x] 3.1 Branding & theme `/customization/theme`. Migration 018: settings `branding.display_name`,
  `branding.tagline`, `branding.logo_url`, `branding.splash_url` (public, empty = built-in).
  `lib/theme-tokens.ts`: the 13 tokens (**same keys as Flutter `AppThemeConfig`**), default black &
  red, 5 presets (Black & red, Midnight blue, Emerald, Royal purple, Gold on black), `normalizeTheme`,
  WCAG `contrast()`. Editor: grouped colour pickers + hex inputs, presets, reset, readability
  warnings (text/background, muted, white on primary), live **phone preview** (reference-style home:
  header, Go pro, red gradient Sport card, tile grid, LIVE row) + **TV preview**; branding card with
  name, tagline, logo + splash upload. Actions `saveTheme` (zod hex per token) / `saveBranding`
  (https only). Read-only roles see disabled controls.
  *Tested:* tsc + eslint clean; `live_theme_check.py` **10/10** (save theme → dirty 'theme', read-only
  role can't save, restore → clean; javascript: URL and wrong type rejected by DB; branding → dirty
  'settings', restore → clean); renders for content manager / marketing manager (disabled) /
  analyst (forbidden); dev log 0 errors.
  *App side pending (Phase 4):* Flutter must apply `theme` (AppThemeConfig.applyJson) and
  `branding.*` from `get_app_config`.
- [x] 3.2 Feature flags `/customization/flags`: card per flag with on/off switch (optimistic, toast
  "publish to send it"), badges (key, platforms, version range, schedule), edit dialog (name,
  description, platforms, from/up-to app version, turn on/off times), search + On/Off filter.
  Server actions `setFlagEnabled` / `updateFlag` (zod, version format, end > start, all/none
  platforms → null) + RLS. Fixed: publish bar needed `connection()` (Next 16 prerender).
  *Tested:* tsc + eslint clean; renders: content manager sees bar + switches + Publish, admin sees
  edit buttons, analyst → /forbidden; dev log 0 errors. *Not tested:* clicking in a browser.
- [ ] 3.2b Feature overrides UI (per user / country / plan) — DB + app config already support it.
- [x] 3.3 + 3.4 Login & panels `/customization/access`. Sign-in card: mode Optional / Required / Off
  (cards), guest use + new sign-ups switches with enforced combinations (required → no guest; off →
  guest only, no sign-ups; optional needs guest), panels per user, connect timeout (s → ms).
  "Choose your panel": list with on/off switch, move up/down (renumbers 10, 20, …), edit dialog
  (name, description, help text, platforms, per-field label/placeholder/required — field **keys and
  types are locked** because the app's provider code reads them), phone preview of the screen + the
  selected connect form. Migration 019: DB trigger keeps **at least one panel type enabled**.
  *Tested:* tsc + eslint clean; `live_access_check.py` **10/10** (disable one → dirty 'onboarding';
  disabling all refused by DB; read-only role can't edit; label/field edit; non-list fields refused;
  auth.mode accepted; >50 panels refused; all restored → clean); renders for content manager /
  marketing manager (no edit buttons) / analyst (forbidden); dev log 0 errors.
- [x] 3.5 Home builder `/customization/home`. `lib/home-sections.ts` = section types (17) with
  allowed sources / layouts / content kinds per type (mirrors DB checks + Dart enums), source params
  (days / match / min_rating). Actions: create / update (type-aware validation, params filtered to the
  source), on/off, move up/down/top/bottom (only changed rows written), delete, set manual picks
  (TMDB id / title match / panel id + panel key — **no hard-coded provider**). UI: numbered section
  list with badges (type, source, layout, picks, platforms, countries, signed-in, scheduled),
  add/edit dialog (only valid options per type, picks editor, platforms, countries, signed-in only,
  show from/until), phone/TV toggle **preview in the app's existing home style** (hero with VIP/4K,
  match cards, continue tiles with progress, ranked Top 10 numbers, channel circles, poster rails).
  *Tested:* tsc + eslint clean; `live_home_check.py` **23/23** incl. **end-to-end targeting via a
  real publish** (country ZZ hidden for others/shown for ZZ, signed-in only hidden for guests,
  next-year schedule hidden, picks with tmdb + panel id reach `get_app_config`, targeted config never
  answered "unchanged"), then test sections removed + republished (config v13 = same content as v11);
  direct rule checks of `config_item_visible` (platform, country incl. unknown, login, schedule);
  renders: content manager full builder, marketing manager read-only; dev log 0 errors.
  Note: in v12 one untargeted test section was briefly in the config (no app reads config yet);
  the test now targets every test section.
- [x] 3.6 Banners `/customization/banners`: cards with image preview, on/off, up/down, edit, delete;
  dialog with phone (16:9) + TV (21:9) image upload, title, subtitle, button text, action (image only /
  open a title by TMDB id or panel id + panel key / category / app screen / https link), shared
  **TargetingFields** (platforms, countries, signed-in only, from/until — `lib/targeting.ts` schema).
- [x] 3.7 Top 10 `/customization/top10`: lists with source (panel best-rated / panel newest / your
  ranking / most watched later), days + min rating, country, active; ranked 1–10 editor with reorder;
  "on home (n)" usage badge; Home builder Top 10 sections must pick a list (`top10_list_id`).
- [x] 3.8 "New / Recently added" rules — covered by Home builder sources (panel newest + "last N days")
  and Top 10 "panel newest".
- [x] 3.9 Sports `/sports` (manual until a sports API is chosen): match list (Live now / Today /
  Upcoming / Last 7 days, team search, pagination), match dialog (teams + competition by name — created
  if new, kickoff, status, score, minute, round, venue, featured, hidden, where-to-watch channel names,
  lineups as text "9 Name FW" + "subs", events "45+2 goal home Player (assist)"), competitions shown /
  featured toggles. Parsers in `lib/sports-parse.ts` with unit tests (`npm test`).
- [x] 3.11 Publish flow: draft → publish bar (3.0) + **Publish history** `/customization/history`
  (versions, notes, who, size, Live badge) + **emergency rollback** (`admin_republish_version`:
  republishes an old snapshot as a new version, drafts untouched; `_restored_from` ignored when
  comparing).
- [x] 3.2b Feature flag **exceptions** (per country / per signed-in user by email, optional schedule;
  user beats country) on the flags page (`admin_flag_overrides`, `admin_user_id_by_email`).
- [ ] 3.12 (later) "Pick from the reference panel": browse Neo in admin (credentials in Vault, server
  side) to choose banner/rail/Top 10 titles by panel id instead of typing ids.
- [ ] 3.13 (when chosen) Sports API sync job (Edge Function + cron) filling the same tables.

**Phase 3 complete (2026-11-15).** Milestone checks: `npm run lint` ✓, `typecheck` ✓, `npm test` ✓,
`npm run build` ✓ (17 routes); all 10 live suites **144 passed / 0 failed** (rls 20, admin mgmt 13,
mfa 12, security settings 5, customization 16, theme 10, access 10, versions 10, home 22, phase3 26);
renders by role for every page; dev log 0 errors. Migration 021 (`…20_phase3_completion`).
Live config content unchanged by tests (only hidden/identical test publishes, then republished).
*Not tested:* clicking through in a real browser (please try); `/sports` read-only view (no current
role has sports.read without sports.write).
- [x] 3.10 Versions & maintenance `/customization/versions`: version card per platform (minimum /
  recommended / latest, https update link, what's new; recommended ≥ minimum, latest ≥ recommended),
  maintenance list (Now / Scheduled / Finished / Off badges, on/off switch, delete) + "Schedule
  maintenance" dialog (title, message, start/end, platforms), Player + Cache & refresh cards built
  with the new generic **`SettingsCard`** (control chosen from the setting's type; min/max/options
  from the DB) + generic `saveSettings` action.
  **Security fix (migration 020):** settings in category `security` (e.g. `admin.require_two_factor`)
  now need `settings.write` (Admin/Super Admin), not just `customization.write`; adding/removing
  settings needs `settings.write`; key/category/type can't be changed via the API.
  *Tested:* tsc + eslint clean; `live_security_settings_check.py` **5/5**; `live_versions_check.py`
  **10/10** (versions → dirty, non-https link / end-before-start / retry>10 / bad live format
  rejected by DB, read-only role can't edit, restored → clean; nothing published); renders for
  content manager and marketing manager (no edit controls); dev log 0 errors.
- [ ] 3.11 Publish flow: draft → preview → publish (bumps config version, app refreshes).

## Phase 4 — Flutter: Supabase + remote config
- [x] 4.1 `supabase_flutter ^2.18.3` in mobile + TV; `core/backend.dart` (URL + **publishable** key from
  `--dart-define-from-file=../../env/app.json`; `env/app.json` git-ignored, `env/app.example.json`
  committed; not configured → app runs on built-in defaults; init never throws).
- [x] 4.2 `RemoteConfigRepository` (`packages/data`, backend-agnostic via injected fetcher): cached
  last-valid config applied **before the first frame**, background refresh with known version
  ("unchanged" = tiny reply), invalid/timeout/offline → keep last config, never goes backwards, one
  request at a time, auto-refresh every `config.refresh_interval_s` + on app resume. App side
  `core/remote_config.dart` (phone reports android/ios, TV reports tv; device country hint): applies
  theme (`AppThemeConfig.applyJson`) + `branding.display_name` (`AppBrand.setDisplayOverride`, launcher
  name unchanged); `remoteConfigProvider` + `featureEnabledProvider(flag)` for screens (unknown flags
  default on); root rebuilds on new config. Wired into both `main()`s. **No screen redesign.**
  *Tested:* analyze clean for new files (phone + TV); `remote_config_repository_test.dart` **7/7** incl.
  **LIVE** call to the real `get_app_config` (v15 config, panel types, home, auth mode; second call →
  unchanged). *Not tested:* running on a device/emulator; APK build with the new plugin (do at Phase 4
  milestone).
- [x] 4.3 Feature switches applied in the **existing** screens (no redesign): phone bottom bar + TV nav
  hide Movies / Series / Live TV / Sports / Kids when off (`sportsEnabledProvider` now = admin flag);
  router guard `featureOffRedirect` (phone + TV) sends any page of a switched-off feature Home
  (movies, series, live, sports, match centre, kids, clips, downloads/offline, search, inbox, my list,
  diagnostics, appearance, parental — exact prefix match); top-bar search + inbox icons, settings
  tiles (diagnostics, appearance, parental), trailer buttons (phone + TV) and picture-in-picture
  follow their flags; admin logo (`branding.logo_url`) replaces the built-in logo in the same spot
  (`AppLogo.remoteUrl`, built-in art as placeholder/fallback).
- [x] 4.4 Gates: `checkAppUpdate()` (phone + TV, used by the existing splash/update screens) now reads
  the admin **version policy** (minimum → must update, recommended → suggested; link + notes) instead
  of the old server; **MaintenanceGate** (phone + TV) shows the admin's maintenance title/message in
  the app's own colours with "Try again", lifts itself when the window ends.
  *Tested:* analyze clean for changed files (no new errors in either app); phone **26/26**, TV **51/51**
  tests (incl. 3 maintenance-gate widget tests + 3 route-guard tests per app).
- Phase 4 milestone (2026-11-15): package tests domain **159** / data **283** / design_system **33**
  pass; phone 26 / TV 51 pass. **APK builds and on-device run NOT done: this PC has no Android SDK**
  (Flutter has Android disabled — `no-enable-android`; no `adb`; only 3.4 GB free on C:; `JAVA_HOME`
  points to missing `E:\java.xml\jbr`). Needs Android Studio/SDK (~8–10 GB) before device testing.
- [→] Sign-in (old 4.3 "optional sign-in/up with Supabase Auth") **moved to Phase 5.7**, right after
  the panel connection, matching the flow "choose panel → connect → optional account" (D17).

## Phase 5 — Provider engine ("Choose your panel")
- [x] 5.1 `ProviderAdapter` interface + unified models + error/status model (spec §3.5).
  *Implemented* in `packages/data/lib/src/providers/`:
  - `provider_models.dart`: `ProviderKind` (keys match admin panel types), `ConnectionStatus` (all 11
    §3.5 states), `ProviderFailure`(+kind → status, retryable), credentials (Xtream / M3U / Stalker) with
    instant local validation, URL normaliser (`parsePanelUrl`), MAC normaliser, storage map, `toString`
    without secrets; `ProviderAccount` (expiry, max connections, formats), `ProviderCapabilities`,
    `StreamRef` → `ResolvedStream` (URLs with credentials built only at play time), channel/movie/series/
    episode/details/EPG models.
  - `provider_adapter.dart`: the interface + `ProviderAdapterFactory` (validates, `unsupported` for kinds
    not registered yet).
  - `provider_http.dart`: `ProviderLimits.fromConfig` (admin settings `providers.connect_timeout_ms`,
    `providers.request_timeout_ms`, `providers.request_concurrency`, clamped), `ProviderHttp` (timeout on
    every call, short login timeout, retries + backoff only for network/timeout/5xx/429, per-panel
    concurrency cap, JSON ≥256 KB decoded in an isolate, HTTP codes → failure kinds incl. 884/512 banned,
    errors never contain URLs).
  - `provider_mappers.dart`: → existing `CatalogCategory`, `LiveChannel` (EPG now/next/progress),
    `MediaItem`, `Episode` (same label helpers as before; no stream URLs stored).
  - Admin: Versions page → new **Panel connections** card (request timeout, parallel requests). Login
    timeout + panel limit were already under Access.
  *Tested:* `flutter test test/providers` 21/21 + mpv tests (split check) 7/7; `flutter analyze` on touched
  files: no errors. Admin `tsc` **not run** (`apps/admin/node_modules` missing — run `npm install` later).
- [x] 5.2 Xtream adapter (auth/account info, categories, live/vod/series, series info,
  vod info, short EPG / xmltv, URL builder, output format choice). Tests with recorded JSON.
  *Implemented:* `packages/data/lib/src/providers/xtream/xtream_adapter.dart` — login → `ProviderAccount`
  (wrong password shapes `[]`/`{}`/auth 0 → unauthorized; Expired status or past `exp_date` → expired;
  Banned/Disabled → banned), categories, live/movie/series lists (header channels skipped, catch-up days,
  tmdb ids, year from date/name, genres split), vod/series info (seasons from episode groups or flat list),
  short EPG (base64, unix strings, bad rows skipped), stream URLs built on device
  (`/live|movie|series/u/p/id.ext`, credentials path-encoded, panel sub-path kept), live format = admin
  `player.live_format` if the account allows it. `XtreamAdapter.register(limits, liveFormat)` adds it to
  the factory (called from the connection manager in 5.5). XMLTV full guide → Phase 6 (EPG sync).
  Fixtures: `test/fixtures/xtream/*.json` = real Neo replies, trimmed, user/pass/host replaced.
  *Tested:* `flutter test test/providers` 40/40 (19 Xtream unit + **LIVE against Neo test account**:
  login 0.5 s, 113/90/95 categories, 68 channels, 114 movies, movie + series details, 4 EPG entries,
  whole run ≈5–6 s); `flutter analyze` providers: no issues. Findings in docs/PROVIDER_PROTOCOLS.md.
- [x] 5.3 M3U adapter (URL/file, EXTINF attrs, groups, tvg-id, isolate parser, dedupe).
  *Implemented:* `providers/m3u/m3u_parser.dart` (BOM/CRLF, header `url-tvg`/`x-tvg-url`, attributes with
  commas inside values, `#EXTGRP`, `#EXTVLCOPT` / `#KODIPROP` headers, duplicate URLs dropped, kind from
  URL shape/extension + "S01E02", stable ids: panel number or sha1 of URL) and `m3u_adapter.dart`
  (one download, catalog built in an isolate when big, concurrent calls share it, series grouped from
  episodes, entry headers applied at play time, `[]`/HTML/empty → badResponse). Full XMLTV → Phase 6.
  Also fixed in `ProviderHttp`: bodies always decoded as **UTF-8** (Latin-1 fallback would garble Arabic);
  HTTP 884 → `unsupported` (was "banned").
  *Tested:* 53/53 offline provider tests (incl. 78k-entry playlist 7.3 MB → 3.6 s); live (opt-in): trial
  line Xtream adapter OK (login 0.53 s, 921/447/388 categories, EPG with "on now"), panel M3U export
  refused → `unsupported` as designed. No real M3U playlist tested live yet (both panels block get.php).
  Live tests are now **opt-in**: `XPLAYER_LIVE_TESTS=1 XPLAYER_LIVE_PANEL=trial|neo` (creds in git-ignored
  `env/test_panels.json` / `neo-channel-tester.html`).
- [x] 5.4 Stalker/MAC adapter (handshake/token, profile, genres, channels, VOD, create_link,
  token renew). Tests.
  *Implemented:* `providers/stalker/stalker_adapter.dart` — endpoint discovery (`/portal.php`,
  `/server/load.php`, `/stalker_portal/server/load.php`), MAG headers + MAC cookie (MAC normalised),
  handshake → profile (blocked → banned, status≠0 → unauthorized) → account info (expiry from `phone` /
  `end_date` / billing dates, many date formats), token renewed once on "Authorization failed",
  genres/categories ("All" dropped), paged lists fetched in parallel (cap for "all" lists), series →
  seasons → episode numbers, short EPG, `create_link` right before play (live fallback to
  `localhost/ch/{id}_` when the portal returns an empty `stream=`). Episode titles left empty for the
  app's locale layer (also changed in Xtream; no English text in the data package).
  Fixtures: `test/fixtures/stalker/*.json` (real portal, MAC/host/token replaced).
  *Tested:* 71/71 offline provider tests (18 Stalker: real samples + fake-portal flow: token renewal,
  paging, live-link fallback, endpoint fall-through); **LIVE once against the user's MAG line**: login
  1.2 s, 921/447/388 categories, 657 movies over 47 pages, **live channel, movie and episode links all
  HTTP 200 (live = real MPEG-TS)**. Generated MAC `00:1A:79:F0:06:3B` registered by the user; line
  expires 2026-11-16 09:29.
- [x] 5.5 Connection manager: multiple panels, secure storage, test connection, status,
  expiry, primary, enable/disable, last sync.
  *Implemented* in `packages/data/lib/src/providers/connections/`: `PanelConnection` (list entry, no
  secrets, tolerant JSON), `ConnectionStore` (list in prefs; credentials **sealed per panel with
  `TokenVault`** — Keystore/Keychain — with the same plain fallback as login tokens on broken Keystores;
  device MAC `00:1A:79:xx:xx:xx` created once, user can set their own), `ConnectionManager` (`test`,
  `connect` = login then save / nothing saved on failure, duplicates update, first panel primary,
  `recheck`/`recheckAll` never throw → status §3.5, `setPrimary`, `setEnabled` (disabled kept, primary
  moves on), `rename`, `remove` (credentials deleted), `markSynced`, adapters cached per panel) and
  `registerProviderAdapters(config)` (limits + `player.live_format` from admin).
  Admin controls already existed: panel types on/off (`onboarding_panel_types`) and panel limit
  (`providers.max_connections`, Access page) — both enforced by the manager.
  *Tested:* 14 unit tests (sealing: password never in prefs; failure saves nothing; dedupe; limits;
  recheck states; vault failure; enable/disable/primary; remove; restart; corrupt data; MAC) →
  provider suite 85/85; analyze clean. Not wired into the apps yet (5.6).
- [x] 5.6a **Phone** — "Choose your panel" flow + My panels (TV = 5.6b).
  *Implemented* (apps/mobile): `core/panels.dart` (`PanelsService` = ConnectionManager + adapters
  registered from admin config, re-registered on new config; saved panels loaded before `runApp`,
  re-checked 2 s after start), `features/connect/` (`ChoosePanelScreen`, `PanelFormScreen`,
  `panel_copy.dart`: admin panel types → options, failure/status/field texts), `features/settings/
  panels_screen.dart` (status dot, expiry, Main badge, make main, check now, on/off, rename, remove,
  pull-to-refresh, add). Same look as the sign-in screen (login widgets made public: `LoginGlow`,
  `LoginField` (+error/submit), `LoginFieldLabel`, `LoginRoundIconBtn`) but theme tokens instead of
  hard-coded colours. Flow: splash → onboarding → **/connect** (no panel) → form → Connect → **/home**;
  account no longer required (guest skips profiles; sign-in = 5.7). Settings → Account → "My panels".
  All texts in `AppCopy` (EN + AR).
  *Tested:* `panels_flow_test.dart` 9 widget/unit tests (admin options, failure texts, choose → form,
  required/URL/MAC errors without network, connect → Home + saved as primary, refused → message, nothing
  saved, Stalker MAC prefilled); full mobile suite 35/35; analyze: no errors in touched files.
  *Not tested on a device* (no Android SDK). In Chrome, panels will fail to connect (browser CORS) —
  screens only. Home rails stay empty until Phase 6/7 feed them from the panel.
- [⏸] 5.6b TV: choose panel → form → test → connect in seconds — **paused by the user (2026-11-15):
  "don't touch TV side yet"**. Resume after the phone flow is complete.
  (account check first, catalog in background, cache-first) — using the app's existing look.
- [x] 5.7 Optional XPlayer account after connecting (Supabase Auth: sign up / sign in, policy from
  `auth.mode`, guest data kept on device and synced after sign-up).
  *Implemented — phone:* `core/account.dart` (`AccountService` over Supabase Auth behind an
  `AccountAuth` interface; error codes → EN/AR messages; local email/password checks; `AccountPolicy`
  from admin `auth.mode` + `auth.guest_enabled` (off ⇒ required) + `auth.allow_registration`; one-time
  offer flag). Existing sign-in / register screens kept their design, now call Supabase (email field,
  "Create account" link; register texts moved to AppCopy). New `/account-offer` screen after the first
  panel ("Save your stuff across devices": Create account / Sign in / Not now). Router: disabled ⇒ no
  account pages; required ⇒ sign-in before Home; optional ⇒ guest. Settings → Account: "XPlayer account"
  row (email + sign out, or Sign in) — signing out never touches panels. Email confirmation is ON in the
  project ⇒ after sign-up the app says "check your email, then sign in".
  *Implemented — admin + DB:* migration `021_admin_users` (`admin_list_users` keyset + search + status,
  `admin_user_counts`, `admin_set_user_status` = users.write, not yourself, not admin accounts, sets
  `auth.users.banned_until` so Supabase Auth blocks sign-in, audit row with reason). Admin **Users** page
  (`/users`, nav enabled): stats, search, status filter, cursor paging, Suspend / Ban / Re-activate dialogs
  with reason (server action: guard + zod). Types regenerated. Toolbar now also resets cursor params.
  *Tested:* mobile `account_test.dart` 10 + updated `panels_flow_test.dart` 10 → mobile suite **45/45**;
  analyze: no errors. **Live DB:** `live_users_check.py` **22/22** (sign-up trigger + display name;
  anon / app user / content manager denied; support agent reads but can't ban; search incl. literal `%`;
  keyset paging; ban ⇒ Supabase sign-in refused; re-activate ⇒ sign-in works; audit with reason;
  self / admin protected; user can't set own status). **Admin `tsc`/lint NOT run** (node_modules missing,
  1.1 GB free disk). Not on a device.
  *Later:* password reset (needs a reset page / deep link; link hidden for now), guest → account data
  sync (Phase 8), Google/Apple sign-in (not enabled in the project).

## Phase 6 — Catalog, cache, sync
- [x] 6.1 Drift local DB: categories, channels, movies, series, episodes, EPG window, sync cursors.
  *Implemented:* `packages/data/lib/src/catalog/` — `catalog_db.dart` (Drift, schema v1, WAL; tables
  categories / channels / movies / series / episodes / epg / sync_state, all keyed by panel; indexes:
  by category+order, by `added` (newest rails from the panel), by tmdb id, episodes by series/season/
  number, EPG by end time) and `catalog_store.dart` (`CatalogStore`: save one category per transaction
  (removed items disappear), keyset pages, newest movies/series keyset across equal dates, series
  details saved when opened, EPG window + prune, sync bookkeeping, counts, `clearPanel`). No
  credentials / stream URLs stored (only the play command Stalker/M3U need). Runs on a background
  isolate (`drift_flutter`). Phone: `core/catalog.dart` (`CatalogService`), a removed panel's catalog is
  deleted (`ConnectionManager.onRemoved`). Admin controls already exist: `cache.catalog_ttl_hours`,
  `cache.epg_retention_hours` (Versions → Cache & refresh) — used by the sync in 6.2.
  *Tested:* 9 store tests on in-memory SQLite (replace-per-category, paging, newest keyset, series
  details, EPG window/prune, sync info, panel isolation, **60k movies: write 1.3 s, page + newest read
  3 ms**) + removal hook test → data 100/100; mobile 47/47; TV analyze: no errors (TV untouched).
- [x] 6.2 Incremental sync per connection (hashes/counts/timestamps), background, resumable.
  *Implemented:* `packages/data/lib/src/catalog/catalog_sync.dart` — `CatalogSyncer` (categories first,
  then live → movies → series category by category, N at a time; resumable: per-category sync time,
  fresh ones skipped within the admin TTL; force = refresh all; login/expired/banned/unsupported ⇒
  stop; one bad category ⇒ skipped and retried next run; N failures in a row ⇒ panel down, stop;
  removed categories pruned with their items; cancellable; progress per panel; EPG pruned by
  retention), `SyncPolicy.fromConfig` (`cache.catalog_ttl_hours`, new `cache.sync_parallel_categories`
  (migration 022, admin Cache card), `cache.epg_retention_hours`). Phone: `CatalogService` runs it
  after the start-up panel check, right after a panel is connected, on app resume; pauses in the
  background; failed sync re-checks the panel (status in My panels). `[SYNC]` log lines.
  *Tested:* 10 sync tests (order, save, resume after cancel, TTL/force, bad category, expired stop,
  panel-down stop, parallel cap, pruning, joined runs, policy) → data 116+; mobile 49.
  *Not yet on a device* — next run, read via remote logs. (Live EPG download = later step.)
- [x] 6.3 Enrichment: match provider items → global catalog (tmdb id / title+year),
  missing metadata via `metadata-tmdb`; admin overrides win.
  *Implemented:* `catalog/metadata_resolver.dart` — `MetadataResolver` (cache first in the local DB
  (schema v2 `metadata_cache`, also caches "no match", retried after 7 d), only titles on screen,
  ≤25 per call, tmdb id first else panel name + year, never throws, `[META]` log), `enrichMedia`
  (global catalog — which carries admin edits via `locked_fields` — wins for plot / poster /
  backdrop / rating; panel title kept). Queries built from panel items (no tmdb id leaks into UI).
- [x] 6.4 Data sources wired: home sections resolve from config + local catalog + global catalog.
  *Implemented:* `catalog/home_content.dart` — `HomeContentResolver` (admin sections / Top 10 /
  picks → the user's panel: newest by panel `added` (+days), panel rating, panel category, admin
  picks matched tmdb → panel id (title must agree) → title; missing items skipped; never TMDB lists);
  `catalog/panel_catalog_repository.dart` — `PanelCatalogRepository implements CatalogRepository`
  (the existing screens' interface): Home feed (admin Top 10 list or newest), lists, categories,
  keyset browse (movies/series/live), search (LIKE; FTS = 7.5), details (panel `get_vod_info` once per
  session), seasons/episodes fetched on first open then stored, related = same category, container
  extension + episode→series for playback, one metadata pass per Home load. Store v2: rating indexes,
  lookups by ids / tmdb / name, search. Phone: `catalogRepositoryProvider` uses it whenever a panel is
  connected (main panel); screens reload when a sync phase finishes or artwork arrives (bundled 3 s).
  *Tested:* 15 new tests (resolver rules, picks matching, metadata cache/batches/offline/merge,
  repository home/browse/details/episodes/search/related) + deterministic cancel test (3× stable);
  **LIVE end to end with Neo + real metadata-tmdb**: sync 360 items in 4.2 s → Home in 53 ms →
  18/20 titles matched (first call 12 s server-side TMDB fetch, background; cached after) → 20/20
  top items with plot + backdrop → browse 90 categories → details (Arabic title, 1h 50m, plot) →
  series 25 episodes → Arabic search. Phase milestone: data 414 / domain 159 / design_system 33 /
  mobile 49 tests pass; analyze 0 errors.
  *Not yet:* on the phone (next run, via logs); playback still on the old backend (7.6); genres,
  continue-watching, favorites, matches, live EPG download → Phase 7.

## Phase 7 — Flutter screens on the new data
Phone done 2026-11-15 (implemented + unit tests; **untested on a device**). TV versions wait (TV paused).
- [x] 7.6 Player on panel streams — `PanelCatalogRepository.resolvePlayback` (stored StreamRef →
  adapter link: Xtream built on device, Stalker `create_link` right before play, M3U playlist URL +
  its headers) → player `_openPanelPlayback`: no lease/backend, guests play, resume from the local
  library, same recovery (busy line wait, one retry, Android-engine fallback). Panel errors in plain
  words (not in panel / panel not answering / panel refused). Tests: 5 unit (`phase6_content_test`
  "7.6"); Stalker live links already covered by the live adapter test.
- [x] 7.1 Home = admin Home builder sections (order, titles, login-only), each drawn with the existing
  rails (poster rail, Top 10 numbers, Continue Watching, Live rail, Matches) — design unchanged; empty
  sections hidden; built-in rails only when no layout is published. `random` source = daily picks
  (same all day). Test: unit (daily picks). Live config checked: 10 sections published.
- [x] 7.2 Live TV + EPG — guide from the panel (`liveGuide`: stored first, ≤1 request / channel /
  15 min, only for the channel being watched), admin flag `epg`; Live screen now reloads quietly when
  synced data arrives (same bug Movies had). Tests: 2 unit. M3U has no guide (XMLTV = later).
- [x] 7.3 Movies / 7.4 Series — lists from the panel (Phase 6); movie details page info (plot, cast,
  director, runtime, trailer, backdrop) from panel details + cached global catalog (`movieInfo`), no
  old-server call; series cast row hidden (panels give none).
- [x] 7.5 Search — panel catalog on the device; every word must match in any order (was: exact
  phrase), `%`/`_` literal (escape bug fixed). D20: no FTS index (measured). "Global" search = later
  if ever needed (rule: what to show comes from the user's panel). Tests: 3 unit.
- [x] 7.7 Favorites / history / Continue Watching — on the device for guests (LibraryStore, already);
  cloud sync = Phase 8.
- [x] 7.8 Sports — matches & lineups from Supabase: migration 027 (`get_matches_between`,
  `get_standings`, security invoker, pushed + called live with the anon key), `SupabaseSports`
  (same models as the match centre screens; UUID → stable number), shown to guests when the admin has
  matches (Sports module) — hidden while the tables are empty. Tests: 4 unit.
- [x] 7.9 Settings — panels, playback, language, parental, about unchanged; old-server rows (profiles,
  package, devices, sign-in requests, security, stream session) shown only with an old-server login
  until Phase 8 rebuilds them on Supabase.

## Phase 8 — Accounts & devices (Supabase; optional account, guests stay local)
Rule: everything the app shows still comes from the user's panel; an account only stores the user's
own data (library, devices, settings). Every module has its admin page in the same step.
- [x] 8.1 Library in the cloud: `user_library` (favorites / my list), `watch_progress` (continue
  watching + history, batched ≤1 write / 30 s per title), RLS by `user_id`; one RPC to pull, one to push
  in batches. App: signed in → sync both ways; guest → stays on the device. Admin: Users → library counts.
- [x] 8.2 Guest → account migration: on sign-up / first sign-in the device library is uploaded once
  (merge, newest wins), then the device copy follows the account.
- [x] 8.3 Devices & sessions: `user_devices` (device id, model, platform, app version, last seen, panel
  type — never panel credentials), app registers on sign-in + heartbeat ≤1/day; user removes devices
  in Settings; device limit from the plan (9.1). Admin: **Devices** module (search, revoke).
- [x] 8.4 Profiles (kids, PIN, avatar) per account (`account_profiles`), library per profile.
  Admin: profile limit per plan. *(done 2026-12-04, see below)*
- [x] 8.5 Account deletion + data export (GDPR / Play Store requirement): RPC deletes the user's rows,
  Edge Function deletes the auth user; export = JSON of the user's rows. App: Settings → Account.
  *(done 2026-12-04, see Log)*
- [x] 8.6 Settings rows that used the old server (profiles, devices, sessions, security) rebuilt on
  Supabase and shown again for signed-in users. *(done 2026-12-04, see Log; app-account MFA = later)*
- [x] 8.7 **Live app** (user, 4 Dec): the app updates by itself like the admin — a published config
  (theme, home, flags, maintenance) applies within seconds; library / profiles / device sign-out
  follow other devices at once. Realtime only on small channels (config version, own rows), never
  catalog; fallback = today's refresh timer. Admin: on/off + interval in settings. *(done 2026-12-04)*
- [x] 8.8 **Push notifications (Firebase Cloud Messaging)** (user, 4 Dec): FCM token per device
  (`user_devices` / guest token table), Edge Function sends with the Firebase service account (Supabase
  secret), admin **Notifications** module sends now / scheduled, targeting (all, platform, country,
  user). Needs your Firebase project (see Waiting on you). Merges with 9.5's inbox.
  *(done 2026-12-04: implemented + backend live-tested; real delivery untested until Firebase is set up)*

  **8.1/8.2 done 2026-11-19 (implemented + tested; untested on a device):** found and fixed first: the
  device library kept only ids, so guests' My List / Continue Watching were empty after a restart (7.7
  was wrongly called done) — `LibraryStore` now keeps a small copy per title (≤600). Cloud: migration
  `20261119000001_user_library` (RLS own rows, `library_push` newest-wins ≤300/batch, `library_pull`
  since), `LibrarySync` (pull → merge → push changes; first sync = whole guest library), app
  `LibraryCloud` (on sign-in, resume, 30 s after a change; signed-in only). Admin: Users list shows
  "N saved · N watching" (migration `…002`, counts only). Tests: 7 unit (store + sync), live
  `live_library_check.py` 10/10 (anon refused, users isolated, newest wins, batch cap),
  `live_users_check.py` all pass, admin tsc OK. Library is per primary panel (panel type + host).

  **8.3 done 2026-11-19 (implemented + tested; untested on a device):** migration `…003_user_devices`
  (no panel logins; RPC-only writes: `device_checkin`, `device_revoke_mine`; admin `admin_list_devices`,
  `admin_device_counts`, `admin_revoke_device` + audit). App `DeviceCheckin`: after an explicit sign-in
  and on start/resume ≤1 per 6 h; a remotely signed-out device signs out and shows a message (global
  `appMessengerKey`). Admin **Devices** module live (search, counts, sign out with reason). Device limit
  per plan comes with 9.1; the user's own "My devices" screen comes with 8.6. Tests:
  `live_devices_check.py` 14/14 (anon refused, isolation, RPC-only writes, revoke → sign-out,
  re-sign-in clears, support agent list/revoke, audit row), admin tsc + types regenerated
  (`npm run db:types`, `next typegen`), mobile 55 + data 77 pass.

## Phase 9 — Business (all controlled from the admin)
- [x] 9.1 Plans & entitlements: `plans` (features, device / profile limits, price label),
  `user_entitlements` (written only by admin / server, never by clients); RPC `get_my_entitlements`;
  app gates features by entitlement (config + plan). Admin: **Subscriptions** module (plans, grant /
  revoke / extend per user, audit).
  *(implemented 2026-12-23; DB pushed; production admin click-through on Vercel; phone device untested — see Log)*
- [x] 9.2 Payments — **manual only** (user, 2026-12-23). No Play Billing, Stripe, or in-app checkout.
  Plans change only by admin grant / extend / revoke in Subscriptions (9.1). Revisit if you later
  want users to buy a plan themselves.
- [x] 9.3 Ads & promotions: `ad_placements` + `ads` (own promos: image, link, schedule, targeting,
  frequency cap); app shows them in the existing banner / rail slots only; no ad SDK until decided.
  Admin: **Ads & promotions** module.
  *(implemented 2026-12-23; DB pushed; production admin `/ads` opened; image save and phone home
  untested — see Log)*
- [x] 9.4 Coupons / referral codes (grant a plan for N days, usage limits). Admin: inside Subscriptions.
  *(implemented 2026-12-23; DB pushed; live redeem; production admin Subscriptions click-through — see Log)*
- [x] 9.5 Notification center: `notifications` (title, body, image, deep link, targeting, schedule) +
  per-user read state; in-app inbox (existing screen) reads it; push (FCM) built but behind the admin
  flag `push_notifications` (off, Q5). Admin: **Notifications** module (compose, preview, send).
  *(implemented 2026-12-23; inbox reads 8.8 `push_campaigns`; live list/read; production admin send; phone rebuild untested — see Log)*

## Phase 10 — Analytics, support, health, hardening, release
- [x] 10.1 Analytics: app sends small aggregated events (app open, play start by kind, panel type,
  errors) in batches; daily rollup table + retention job. Admin: **Analytics** module (active devices,
  plays, panel types, top titles from XPlayer watch stats — also a Top 10 source).
  *(implemented 2026-12-23; DB pushed; live ingest + admin overview; phone rebuild untested — see Log)*
- [x] 10.2 Support & reports: app "Help & feedback" → `support_tickets` (+ device info, last log lines,
  never credentials); "Report a problem" on a title. Admin: **Support** module (reply, status).
  *(implemented 2026-12-23; DB pushed; live submit/list/reply; production admin checked; phone rebuild untested — see Log)*
- [x] 10.3 Provider health: per panel host (never credentials) error / timeout / 429 rates from app
  logs, rolled up daily. Admin: **Providers** + **Health** modules (Supabase status, edge function
  errors, log volume).
  *(implemented 2026-12-23; DB pushed; live rollup + admin RPCs; production admin checked; phone rebuild untested — see Log)*
- [x] 10.4 Admin **Settings** module: every `app_settings` key in one searchable page (the cards on
  Versions stay as shortcuts).
  *(implemented 2026-12-23; settings.read can list keys; production admin checked — see Log)*
- [x] 10.5 Security audit: RLS tests for every table (`supabase/tests`), secret scan of the repo,
  storage bucket policies, rate limits on public RPCs.
  *(implemented 2026-12-23; 63/63 tables RLS on; live audit + secret scan passed — see Log)*
- [x] 10.6 Release prep: release signing (user's keystore), privacy policy + data-safety form text,
  store listing texts/screenshots, version bump flow. Low-end TV box performance waits for TV.
  *(implemented 2026-12-23; privacy/store texts + bump script; signing waits on keystore; screenshots and TV perf wait — see Log)*

## Phase 11 — Public website (download page, about, legal)
- [x] 11.1 `apps/web` (Next.js 16.4.6, separate from the admin so the public site ships no admin code):
  Home (hero, features, screenshots), Download (APK link + Play Store / App Store badges), About, FAQ,
  Contact, Privacy policy, Terms. Fast static pages, SEO metadata, dark theme from the app's tokens.
- [x] 11.2 All website content from the admin: `site_content` (texts, images, FAQ, legal pages) +
  `app_downloads` (APK version / file / size / SHA-256, store links) — admin **Website** module with
  preview + publish; the APK file in a public Storage bucket (or an external link).
- [ ] 11.3 The app's own "update available" uses the same `app_downloads` row (one source).
- [x] 11.4 Deployed: Vercel `onnplayer-web` (GitHub, root apps/web) on https://onnplayer.com, www → 308 apex,
  https://download.onnplayer.com → Download page. Cloudflare DNS (DNS-only): apex A 216.198.79.1 / 64.29.17.1,
  www + download CNAME → project vercel-dns host.

## Phase 12 — Admin panel UI refresh
- [ ] 12.1 One look for every page: page header (title, description, actions), cards, empty / loading
  states, tables with search + filters, consistent forms; dashboard with real KPIs (users, devices,
  plays, errors) once 10.1 exists. Follow the user's "taste" skill once installed.
- [ ] 12.2 Every "Soon" module in the sidebar becomes real (done by the steps above) — none left greyed.

## Phase 13 — User request 2026-12-30 (Android phone first)
- [x] 13.1 Fix: red screen on the profile switch. Cause (device log 28 Dec, Pixel 8): guest pushed
  `/profiles` → router redirected that page to `/home` while `/home` was on the stack → duplicate page
  key assertion. Now one helper (`core/profile_nav.dart`) opens the picker only when profiles exist,
  otherwise the account offer. Also fixed: Parental controls changed the session during build (crash
  log 28 Dec) and the player loader overflow in small windows (29 Dec).
- [x] 13.2 Fix: downloads did nothing. Cause: they still asked the retired old XPlayer server for a
  "download grant". Now the file comes straight from the panel (link resolved per run); HLS (`.m3u8`)
  links are saved as one `.ts` file with resume (`HlsDownloader`). Offline play counts a successful
  panel check as the check-in (the old `/me` never runs any more).
- [x] 13.3 Fix: expired panel + Reconnect. Device log: the Xtream line itself answers `status=Expired`
  (exp 28 Dec), so no reconnect can work. Check now logs in fresh (cached session dropped) and says
  why (expired / refused / unreachable); new **Update login** (same panel id, history kept).
- [x] 13.4 EPG (Stalker test portal stream4k, MAC in `env/test_panels.json` only): live probe 10,523
  channels, 10,060 with guide id, 4,019 with archive (4–5 days); guide + catch-up links play (m3u8).
  Live TV: **EPG** toggle (only channels with a guide, filtered in SQLite), Replay badge + guide button
  on channel cards; from the guide: now → live channel, recorded → catch-up player.
- [~] 13.5 New phone design (implemented, first pass): new default tokens (pure black, grey cards, red,
  yellow stars), flat chips/glass, icon-only bottom bar with red dot, top bar = menu · search pill ·
  profile, 16:10 hero with dots (no arrows), red pill chips under the hero, plain section headers,
  posters with title + ★ under the art, Continue cards with play mark + thin red line, My List as
  WatchList cards (Play + Download), splash black→deep red, welcome = poster collage + Get Started.
  Inactive "Onn Player" theme preset in migration `20261230000001` (live theme in Supabase is blue —
  activate the preset in admin Theme + publish). Not yet: details page, player, settings, Live TV
  layout restyle beyond tokens.
- [~] 13.6 New logo (power ring + play, "ONN PLAYER") in all brand PNGs + launcher icons regenerated.
  Start animation: `tool/branding/make_onn_intro.sh` (ffmpeg → `onn_intro.webp`), splash plays it
  once (falls back to the old animated mark if the file is missing). Generated: ffmpeg renders 72 frames,
  img2webp packs them (Homebrew ffmpeg has no WebP encoder) → 296 KB, 2.4 s. Frames checked on a contact sheet.
- [~] 13.7 Home banner: admin Banners that point at a title are now resolved in the user's panel and
  slide first (`HomeFeed.bannerTitles`). Movie trailer (TMDB YouTube key) fades in muted after 2 s
  (`HeroTrailer`, webview_flutter, no controls, touches go to the banner; slides wait 12 s).
- [~] 13.8 Admin: Banners page has a "Banner trailers" card (`home.hero_trailer`,
  `home.hero_trailer_delay_s`). Migration `20261230000001` **pushed to production 2026-12-30**
  (checked: both settings rows present; "Onn Player (black & red)" theme row present, inactive).

---

## Feature → admin control map (every app feature must be controllable)
| App feature (today) | Admin module | Phase |
|---|---|---|
| App name, logo, splash, theme colours | App Customization → Branding & Theme | 3.1 |
| Home rails (Top 10, New, Recently added, Trending, Continue watching, categories) | Home builder / Top 10 / New rules | 3.5, 3.7, 3.8 |
| Hero banners / promos | Banners | 3.6 |
| Live TV + EPG | Feature flags + Catalog (channels, EPG sources) | 3.2, 6 |
| Movies / Series / details / trailers | Catalog (global + overrides, TMDB) | 1.5, 6.3 |
| Sports: match centre, lineups, standings | Sports | 3.9 |
| Kids section, parental PIN | Feature flags + Catalog categories (kids) | 3.2 |
| Clips feed | Feature flag + Home builder section | 3.2, 3.5 |
| Search | Settings (search behaviour) | 3.10 |
| Downloads / offline | Feature flag + plan entitlement | 3.2, 9 |
| Profiles, avatars | Users / Plans (profile limit) | 8, 9 |
| Login, register, MFA, sessions, devices, TV pairing | Login policy, Users, Devices | 3.3, 8 |
| Notifications inbox / alerts | Notification center | 9 |
| In-app update / min version / maintenance | App versions & maintenance | 3.10 |
| Player prefs (speed, audio/subtitle defaults, decoder) | Player defaults | 3.10 |
| Appearance presets, language (EN/AR/UR) | Theme + Languages | 3.1 |
| Subscription screen | Plans & entitlements | 9 |
| Diagnostics / speed test | Feature flag | 3.2 |
| Legal (terms, privacy) | Settings → Legal pages (rich text) | 3.10 |
| Choose your panel (Xtream/M3U/Stalker) | Onboarding panel types | 3.4 |

## Old backend → new source (what the app used to get from our server)
| Old endpoint (removed server) | New source |
|---|---|
| `/catalog/live|vod|series/categories`, lists, `/catalog/vod/:id/info`, `/catalog/series/:id` | Provider adapter (Xtream/M3U/Stalker) + local cache |
| Missing metadata (posters, cast, backdrops, trailers) — app used to call TMDB | `metadata-tmdb` `resolve` on demand → global catalog (cached once for all users) |
| `/catalog/top10` | `top10_lists` via app config: panel rating / panel newest / admin picks / watch stats (no TMDB lists) |
| Home rails (new, recent, trending…) | `home_sections` computed on device from the user's panel (provider_added / rating / category), admin picks, random |
| `/sports/*`, `/features/sports`, match lineups | Sports tables (admin) |
| `/catalog/version`, `/catalog/counts` | Local sync cursors + config version |
| `/me`, `/me/subscriptions`, `/profiles…`, favorites, history, my-list, continue-watching, reminders | Supabase Auth + user tables (RLS); local-only for guests |
| `/devices…`, `/auth/sessions…`, heartbeat, TV pairing (`/auth/device/code`) | Supabase tables + Edge Function (Phase 8) |
| `/playback/lease`, `/playback/report`, `/playback/active` | Not needed (direct provider URLs); progress → watch_history batches |
| `/notifications/*` | Notification center tables (Phase 9) |
| `/downloads/*`, quota | Entitlements (Phase 9) |
| `/auth/mfa/*`, `/parental-pin*` | Supabase Auth MFA; parental PIN local + synced setting |
| `/app/settings`, `/app/version`, signed config | `get_app_config` RPC (versioned) |

## Research notes (2026-11-14)
- Protocols: see `docs/PROVIDER_PROTOCOLS.md`. Third-party docs disagree on some
  parameter names (e.g. `series_id` vs `series`) → adapters must be tolerant and tested
  against real panels.
- Admin design references: official shadcn/ui dashboard blocks, "Next.js shadcn
  Dashboard Starter", "next-shadcn-admin-dashboard", Shadboard (sidebar + data tables +
  charts, dark/light, command palette). We build our own on shadcn blocks — no paid template.
- Next.js + Supabase security: per-request server client (RLS applies), `getUser()`
  not `getSession()` on the server, service role only in a `server-only` module,
  check auth + permission inside every server action, roles in `app_metadata`/tables.

## Log
- 2026-12-31 — **App on Google Play (internal testing).** User created "Onn Player" (com.onnplayer.app), uploaded
  6.0.45 (154) to Internal testing (Play App Signing) and invited the service account. *Checked via API:*
  `play_upload.py --check` OK; track `internal` → release "154 (6.0.45)" status completed. Phone install from the
  tester link first showed "Something went wrong on our end" (new-app propagation / opt-in; not the build).
  From now on uploads go through `tool/release/play_upload.py`. Production needs a 12-tester / 14-day closed test
  (personal account).
- 2026-12-31 — **Play Console CLI publishing prepared.** User has a personal Play developer account ("Devithon";
  personal ⇒ 12 testers × 14 days closed test before production). Enabled `androidpublisher` API on
  `onnplayer-192fa`, created service account `play-publisher@onnplayer-192fa.iam.gserviceaccount.com`, key in
  `~/Keys/onnplayer/play-publisher.json`. `tool/release/play_upload.py` (no extra packages; openssl-signed JWT):
  upload .aab → track → notes → commit. *Tested:* token works (API answers "Package not found" until the app is
  created). Waiting on the user: create the app, first manual upload, invite the service account.
- 2026-12-31 — **Play Store readiness pass; phone 6.0.45+154 (AAB + APK, upload-key signed).** User: speed test said
  "server not configured", profile still showed "CK", "check everything". Speed Test rebuilt (old /config/app,
  /me, /catalog/version probes → Supabase config RPC + main panel check + Cloudflare download). Shared `UserAvatar`
  (top bar, Settings, My account): no CK / fake VIP. Read-only sweep (subagent) → fixed: fake VIP on every profile
  (now KIDS label on kids profiles), fixed "4K ULTRA HD • VIP" on login, admin wording ("Control Panel messages"
  channel, "stopped from the control panel", "when backend is live"), push tap now marks read via the Supabase inbox
  (payload key `campaign`), History falls back to the local library, Downloads stops polling the old grant
  server, raw "Download failed (Type)" text. Play: package **com.onnplayer.app** (Firebase app re-registered, env
  updated), upload keystore created (outside the repo), `PLAY_STORE` Dart define + Gradle env switch → Play build
  has no self-update path, no REQUEST_INSTALL_PACKAGES, no CAMERA (verified in the merged release manifest).
  Files: `dist/onn-player-6.0.45-play.aab`, `dist/onn-player-6.0.45.apk` (git-ignored). *Tested:* data 524 +
  mobile 64 tests, analyze 0 errors, signer + package + permissions checked. *Not tested:* on a device (phone not
  connected) — new package installs as a separate app (old com.xplayer.app stays until uninstalled).
  Still open: TV app ("CK" in tv_shell; TV paused), reminders / package order sync only on the device.
- 2026-12-31 — **Support e-mail everywhere + account deletion verified end to end.** The website privacy page's
  Contact line showed an admin hint (copied from docs/PRIVACY_POLICY.md) → real address + delete-account link
  (page + doc). `app.support_email` = support@onnplayer.com, published as config **v55** (migration
  `20261231000008`, audit row). In-app path checked in code (Settings → Account → Onn Player account → Delete
  account → password → Delete for good → `account-delete`). Live test with a throwaway account
  (support+deltest…@onnplayer.com, confirmed via SQL): sign in 200; wrong password → 403 `wrong_password`; right
  password → 200 `{ok:true}`; sign in afterwards → 400 invalid_credentials; 0 rows left in auth.users; audit row
  `account_self_delete`. Test credentials deleted. *Not tested:* the same tap-through on a phone.
- 2026-12-31 — **Store links: privacy + account deletion.** Privacy: https://onnplayer.com/privacy. New page
  https://onnplayer.com/delete-account (migration `20261231000007`, admin-editable, footer, stays open in
  coming-soon mode): in-app steps (Settings → Account → Onn Player account → Delete account, password re-check,
  instant via `account-delete`), e-mail request to support@onnplayer.com (within 30 days), what is deleted / kept.
  Also fixed the old "Crunch" name in the Arabic / Urdu "My Onn Player" label (next app build).
  *Tested:* /delete-account 200 with content, footer link present.
- 2026-12-31 — **Guest bell + inbox, avatar fix; phone 6.0.44+153 (installed LE2110).** Push arrived but guests had
  no bell (inbox was signed-in only) and the top-right avatar showed the old placeholder "CK" + "VIP" for everyone.
  Migration `20261231000005_guest_inbox`: `get_public_notifications` (anon; sent broadcasts for all/guests, no
  per-user ones, 60 days). App: bell for everyone (admin flag `notification_inbox`); guests' inbox from that RPC,
  read state on the device; unread badge for guests; avatar = person icon for guests, avatar/initials for
  accounts; plan pill only for a paid plan (Entitlements), DEMO in demo. *Tested:* anon RPC returns the 2 test
  campaigns; mobile 64 tests pass, analyze 0 errors; on the device the bell showed badge 2 and the person icon.
  *Not tested:* opening the inbox list on the device (my tap opened the player instead; the new loader showed).
- 2026-12-31 — **Push verified on the LE2110.** 6.0.42 installed → "PUSH registered (guest)", token in
  `push_tokens` (only device). Test campaign (Android, guests) via the `push-due` cron → FCM: targeted 1, sent 1,
  failed 0; notification on the phone ("Test notification — push is working"). Its status-bar icon was the old
  XPlayer "X" (`ic_stat_notification.png`, FCM default + playback/sync services) → replaced by the white Onn vector
  (+ keep.xml); phone **6.0.43+152** built and installed; second test push: sent 1 / failed 0, status bar shows the new Onn ring + play icon (verified on the device).
- 2026-12-31 — **Firebase push set up (Android).** Firebase project `onnplayer-192fa`; Android app
  `com.xplayer.app` registered with the Firebase CLI; public ids in `env/app.json` (git-ignored). Service-account
  key creation was blocked by the org policies `iam.managed.disableServiceAccountKeyCreation` (user turned it off
  in the console) and the older `iam.disableServiceAccountKeyCreation` (turned off for this project only via the
  Org Policy API, after enabling orgpolicy + iam APIs on the project). Key for `firebase-adminsdk-fbsvc` created
  via the IAM API and stored straight into Supabase secret `FCM_SERVICE_ACCOUNT` (local copies deleted, never
  printed). Phone build **6.0.42+151** with Firebase built (not installed: device not connected).
  *Not tested:* device token registration and a real push (needs the phone + admin → Notifications → Send now).
- 2026-12-31 — **Real screenshots, Downloader code, support e-mail.** Website: real Onn Player screens (demo
  mode, Blender CC BY films, credited) in the hero + a phone gallery (`apps/web/public/screens`, migration
  `20261231000003`); copying nowseen.app's images/videos declined (their copyright/brand). Downloader code
  **1379665** (aftv.news/1379665 → onnplayer.com/download, checked) shown as a "Install on your TV" box on
  /download, editable in admin → App downloads (`site_settings.downloader`, migration `20261231000004`).
  Contact e-mail **support@onnplayer.com** (site footer + Contact page). Cloudflare Email Routing on
  onnplayer.com: rule support@ → usmanalishan661@gmail.com (destination verified; MX route1–3.mx.cloudflare.net,
  SPF). Receive only — replying *as* support@ from Gmail needs an SMTP sender (not set up).
  *Tested:* live /download shows the code, /contact + footer show the address, MX/SPF resolve on 1.1.1.1.
  *Not tested:* a real e-mail sent to support@ (please send one to confirm it lands in Gmail).
- 2026-12-31 — **Website live on onnplayer.com.** Vercel project `onnplayer-web` connected to GitHub; domains
  onnplayer.com / www (308 → apex) / download.onnplayer.com added; Cloudflare records created with the `cf` CLI.
  APK 6.0.41 published as GitHub Release `v6.0.41` (public asset, SHA-256 a4dca991…e601) and listed via
  migration `20261231000002_first_app_download`. *Tested (live, public DNS):* apex 200, www 308, download 200
  (Download page), robots/sitemap/manifest/OG image/icons 200, legal pages 200, 404 page, canonical + OG tags;
  revalidate after a DB change updated /download at once; admin /website/* deployed (redirect to sign-in).
  *Not tested:* the admin Website screens signed in; your router may still cache old DNS for a while.
- 2026-12-31 — **Phase 11 website (user: reference nowseen.app, 100% admin-controlled, Vercel, onnplayer.com +
  download.onnplayer.com, SEO).** Migration `20261231000001_website` (live): `site_settings` (status
  live/coming_soon/maintenance, brand, theme, nav, footer, socials, SEO, coming-soon screen, announcement),
  `site_sections` (ordered blocks: hero/features/panels/devices/steps/showcase/stats/faq/cta/text),
  `site_pages` (Markdown: privacy, terms, contact), `app_downloads`, `site_waitlist` (insert only via
  rate-limited `join_waitlist`), permissions `website.read/write`, RLS + audit triggers, images in
  `app-assets/site/`. Site `apps/web`: Cache Components, content cached under tag "site" (5 min) + admin
  calls `/api/revalidate` (secret) after each save; coming-soon/maintenance gate (privacy/terms/contact
  stay open, robots noindex); proxy rewrites `download.*` → /download; SEO: metadata from admin, canonical,
  OG/Twitter, generated OG image + icons, sitemap, robots, manifest, JSON-LD (Organization,
  SoftwareApplication, FAQPage). Admin module **Website**: status, brand/menu/SEO, home blocks, pages,
  downloads, waitlist. Vercel project `onnplayer-web` (root apps/web, hnd1, env set; admin got WEBSITE_URL +
  secret). *Tested:* anon REST (reads published only, writes 401), web lint/tsc/build, local run (home 200,
  robots, sitemap, title/description, JSON-LD), revalidate 401/200, desktop + mobile screenshots; admin
  tsc + eslint. *Not tested:* admin screens in a browser (needs an admin login), coming-soon live toggle.
- 2026-12-30 — **Why stream4k blocked us + fixes (user: "gentler download and fix all"); phone 6.0.41+150.**
  Analysis (logs): first 429 at 17:32:19 after 5 logins in ~60 s. Causes: (1) my live probe from the Mac
  used the same MAC → the portal threw the phone's session out twice ("unauthorized (token)") → login
  ping-pong; (2) full Stalker download ran 3 categories at once, 300 ms apart (~4,000 titles in 105 s ≈
  2–3 requests/s) + screens opening ~44 categories/min; (3) Refresh (force) ignored the cool-down and
  restarted all 538 categories (tapped 3× after the first connection cuts at 17:28).
  Fixes: full download 1 category at a time, 1 s gap (app defaults + live config **v53**, migration
  `20261230000003`, audit row); gap doubles (×2…×8) after the first failed category; 429 / ban stops the
  run at once and starts the 30 min cool-down; Refresh honours the cool-down and the host's 429 pause
  (shows "works again in about N min") and skips categories finished in the last 30 min; Stalker logins:
  max 3 a minute, and a session thrown out twice in 2 min ⇒ "MAC in use on another device", no login for
  2 min (status "In use on another device"). Rule for me: never probe a user's portal with their MAC while
  their device uses it.
  *Tested:* new tests (429 stops sync + refresh waits; MAC-in-use stops logins); data 524, design_system 36,
  mobile 64 pass; analyze 0 errors. *Not tested:* on the phone after the portal limit clears.
- 2026-12-30 — **"Unreachable" = Cloudflare rate limit on stream4k; fix + phone 6.0.40+149 (installed LE2110).**
  Logs 17:48+: every request to tv.stream4k.cc → HTTP 429 "error code: 1015" (Cloudflare limit on this
  network's IP; the Mac on the same network gets 429 too). Likely tripped by today's full catalog sync + live
  probes. The app made it worse: login checks ignored the 429 pause, every login tried 3 paths (2 always 404),
  and it said "Unreachable". Fixes: 429 pause now also holds login checks (403 still lets them through);
  handshake stops at 429/banned; working API path remembered per portal (`.api` pref, tried first); status
  "Busy (rate limit)" + clear message in panels / Check / player. No more probes sent to the portal.
  *Tested:* new tests (429 holds logins; path remembered; 429 stops search); data 522, design_system 36,
  mobile 64 pass; analyze 0 errors. *Not tested:* on the phone after the limit clears.
- 2026-12-30 — **Player loader, new avatars, notification icon; phone 6.0.39+148.**
  * Player: the native engine set "ready" right after play(), before the first picture → ~3 s black
    screen (user). New `_awaitingFirstFrame`: loader stays until video moves (12 s fallback).
  * Loader art: the old C→4→K "bolt" (previous brand) removed from `AppSplashBrand`; playback loader =
    Onn mark in a spinning red ring + "Loading…".
  * Avatars: the 30 "Lorelei" faces (shared with the old LG/Samsung apps) replaced by "Notionists" by Zoish
    via DiceBear, CC0 1.0 (license in each SVG + `assets/avatars/LICENSE.txt`), black/red backgrounds; same
    keys face01–30 so saved profiles keep their slot.
  * Notification icon: the old full-colour XPlayer "X" PNGs were stripped by release resource shrinking
    (`[Push] local notifications unavailable … ic_notification_app`) → white vector Onn mark +
    `res/raw/keep.xml`.
  *Tested:* design_system 36, mobile 64 pass; mobile + TV analyze 0 errors. *Not tested:* on the phone yet.
- 2026-12-30 — **Device check LE2110 (6.0.38, user "check logs") + Stalker movie start fix.** Logs: no crash;
  stream4k connected in 2.7 s; live plays (~4.5 s); catch-up guide from the epg module (24 programmes, 17
  recorded) and a recorded programme played; movies played but every start paid one failing create_link
  (~3 s). Sync paused after 119/543 categories (portal closed connections; 30 min back-off as designed).
  Not in the logs (not tried yet): download, guest profile switch, Update login, EPG toggle (does not log).
  Fix: file rows' own cmd answers "nothing_to_play" on stream4k, `/media/file_<id>.mpg` works → learned per
  portal (`.fileid` pref) and tried first. *Tested:* live probe `test/live_probe/stream4k_movie_link_probe_test.dart`
  — later movies 3.2 s → 0.7 s, 0 failed calls; data tests pass. *Not tested:* on the phone (needs a new build).
- 2026-12-30 — **Onn theme activated + published (user: "activate the onn theme").** Migration
  `20261230000002_activate_onn_theme`: active theme → "Onn Player (black & red)", config version **52**
  published (same snapshot builder as Publish) + `audit_logs` row (actor null, via migration; `log_audit()`
  needs an admin session — first attempt refused and rolled back, v51 id unused). Checked before: the
  only other unpublished drafts were the two trailer settings. *Checked:* public `get_app_config`
  (android) returns v52, primary `#E3121F`, background `#000000`. Old blue theme row kept (inactive).
- 2026-12-30 — **Phone APK 6.0.38+147 built (not installed).** `flutter build apk --release` in
  `apps/mobile` → `apps/mobile/build/app/outputs/flutter-apk/app-release.apk` (126.5 MB). Label "Onn Player",
  package `com.xplayer.app`, signed with this Mac's debug certificate (installs over 6.0.37; not for Play).
  Phone-only bump (TV paused at 6.0.36). *Checked:* aapt badging + apksigner. *Not checked:* on a device.
- 2026-12-30 — **Migration pushed; remaining screens restyled.** `supabase db push --remote` applied
  `20261230000001` (dry run first: only that file). Details / Settings / Live TV tiles / shared button +
  badges restyled; hard-coded colours → tokens. Poster tests rewritten for the new layout.
  *Tested:* design_system 36, mobile 64, TV 51 pass; mobile + TV analyze 0 errors; web preview screenshots
  of Home, Live TV, details, Settings. *Not tested:* on a phone.
- 2026-12-30 — **13.1–13.4 implemented (phone).** Read the Pixel 8 device logs (`app_logs`, 6.0.37 debug):
  red screen = duplicate page key on `/profiles` as guest; downloads = old grant server; "token expired"
  = Xtream line expired at the provider. Fixed as in Phase 13. EPG: live probe on stream4k (opt-in test
  `packages/data/test/live_probe/`), `MediaItem.hasGuide/catchupDays`, `guideView()`, EPG toggle,
  guide sheet from the channel list.
  *Tested:* domain 159, data 519 (+ new HLS / update-login / EPG filter tests), design_system 35, mobile 64
  — all pass; mobile + TV analyze 0 errors; live probe passes. *Not tested:* on a phone (no device here):
  profile switch, a real download, Update login, EPG toggle and catch-up from the list.
- 2026-12-30 — **13.5–13.8 first pass.** New tokens + components, Home/My List/splash/welcome redesign,
  new logo + launcher icons, ffmpeg intro script, banner titles first + muted trailers, admin trailer
  card + migration (not pushed). Design checked in a web preview (`--dart-define=XP_PREVIEW_ROUTE=/home`,
  demo catalog, headless Chrome screenshots) — not on a phone. *Tested:* analyze 0 errors on touched
  files, admin `tsc`. Trailers cannot run in the web preview (webview) — untested.
- 2026-12-23 — **10.1 Analytics (implemented; DB live on xplayer; phone not rebuilt).**
  Migrations `20261223000007_analytics` + `20261223000008_analytics_day` + `20261223000009_analytics_vars`
  pushed. Tables `analytics_events`, `analytics_daily`, `analytics_device_days`, `analytics_title_daily`
  (RLS on). RPCs `record_analytics_events`, `get_watch_stats`, `admin_analytics_overview`. Flag
  `analytics`. Retention cron `analytics-retention`. Phone batches opens / plays / errors. Top 10 and
  popular/trending `watch_stats` match titles to the user's panel. Admin Analytics page.
  *Tested:* `flutter test` analytics parser + watch-stats home matching; admin `tsc` + eslint.
  Live REST: junk skipped, anon cannot read raw events or overview, watch stats returned the test
  title, analyst overview showed the plays, flag off stored nothing. Test rows and users deleted.
  *Not tested:* phone / TV rebuild and on-device event upload.
- 2026-12-23 — **10.1 production admin.** PR #6 merged. Vercel Ready
  (`xplayer-jz8b249gw` → https://xplayer-sigma.vercel.app). Analytics page opened (zeros). One test
  batch then showed 1 device, 1 open, 1 play, M3U, Android, and title “Production Analytics Title”.
  Feature flags listed Usage analytics. Top 10 edit listed “Most watched on XPlayer”. Test rows deleted.
  Next step: 10.2 Support.
- 2026-12-23 — **10.2 Support (implemented; DB live on xplayer; phone not rebuilt).**
  Migration `20261223000010_support` pushed. Tables `support_tickets`, `support_replies` (RLS on).
  RPCs `submit_support_ticket`, `admin_list_support_tickets`, `admin_reply_support_ticket`,
  `admin_set_support_status`. Phone Help & Support and movie/series “Report a problem” send tickets
  with device id and the last scrubbed log lines. TV Help uses the same RPC. Admin Support lists,
  replies and closes tickets.
  *Tested:* admin `tsc` + eslint on Support. `flutter analyze` on the touched phone/TV files (no new
  errors). Live REST: anon submit, URLs/password log lines dropped, anon cannot read, support agent
  list/reply/close, 6th ticket in an hour refused. Test rows and users deleted.
  *Not tested:* phone / TV rebuild and on-device send.
  Next step: production admin check, then 10.3 Provider health.
- 2026-12-23 — **10.2 production admin.** PR #8 merged. Vercel Ready
  (`xplayer-fg03q3uoi` → https://xplayer-sigma.vercel.app). Support listed the test ticket.
  Reply saved and shown on the ticket. Status Closed. Audit log listed the support ticket writes.
  Test ticket deleted.
  Next step: 10.3 Provider health.
- 2026-12-23 — **10.3 Provider health (implemented; DB live on xplayer; phone not rebuilt).**
  Migration `20261223000011_provider_health` pushed. Table `provider_health_daily` (RLS on). Hourly
  rollup from PANEL app logs: host only, counts for OK / error / timeout / 429. Admin Providers page
  and Health page (Supabase auth/REST, edge function answers, log volume). Function runtime errors
  stay in the Supabase dashboard.
  *Tested:* admin `tsc` + eslint on Providers and Health. Live REST: test host counted timeout, two
  429s and one 500; userinfo not stored; anon/plain user refused; content manager reads Providers;
  admin reads Health overview. Test rows and users deleted.
  *Not tested:* phone rebuild uploading real panel logs. TV does not upload remote logs yet.
  Next step: production admin check, then 10.4 Settings.
- 2026-12-23 — **10.3 production admin.** PR #10 merged. Vercel Ready
  (`xplayer-bkjx37k19` → https://xplayer-sigma.vercel.app). Providers listed test host
  `prod-health.example` with 3 requests, 1 OK, 1 timeout, 1× 429. Health showed log volume,
  Auth 200, REST 401 as Up, and the three edge functions answering 405.   Test rows deleted.
  Next step: 10.4 Settings.
- 2026-12-23 — **10.4 Settings (implemented; DB live on xplayer).**
  Migration `20261223000012_settings_read` lets `settings.read` list `app_settings`. Admin Settings
  page lists every key, searchable, grouped by category. Versions / Login / Theme stay as shortcuts.
  *Tested:* admin `tsc` + eslint. Live REST: anon and plain user cannot list settings; admin lists
  player and diagnostics keys. Test users deleted.
  Next step: production admin check, then 10.5 Security audit.
- 2026-12-23 — **10.4 production admin.** PR #12 merged. Vercel Ready
  (`xplayer-ogm0fvmd6` → https://xplayer-sigma.vercel.app). Settings listed every category, including
  player, diagnostics and security. Search `player.buffer` showed only Target buffer. Versions still
  showed the Player / Cache / Diagnostics cards.
  Next step: 10.5 Security audit.
- 2026-12-23 — **10.5 Security audit (implemented; DB live on xplayer).**
  Migrations `20261223000013_security_audit` + `20261223000014_coupon_rate_persist`. All 63 public
  tables have RLS. Anon lost table grants on sensitive user/push/plan tables. Internal live/config
  helpers are no longer executable by anon. `app-assets` stays the only bucket; anon cannot upload.
  Push register is capped at 20/device/minute. Coupon redeem is capped at 10/user/minute and returns
  the error so the counter is kept. Secret scan of tracked files found no keys.
  *Tested:* `live_security_audit.py` ALL PASS; `secret_scan.py` ALL PASS; hosted table list 63/63 RLS;
  admin `tsc`. Phone coupon screen handles the returned error (rebuild untested).
  Next step: 10.6 Release prep. Signing still waits on your keystore.
- 2026-12-23 — **10.6 Release prep (implemented; signing waits on your keystore).**
  In-app privacy copy updated (EN/AR/UR). Store texts: `docs/PRIVACY_POLICY.md`,
  `docs/PLAY_DATA_SAFETY.md`, `docs/STORE_LISTING.md`. Version bump:
  `python3 tool/release/bump_version.py` (show) or `--patch/--minor/--major` for phone + TV.
  iOS `PrivacyInfo.xcprivacy` lists email, support, analytics and diagnostics (tracking off).
  Current versions left at phone `6.0.36+145` and TV `6.0.36+146`.
  *Tested:* `flutter analyze` on legal copy (no issues); `flutter test` legal copy (2 pass);
  bump script show + `--patch` then restore. No `key.properties` on this Mac.
  *Not tested:* signed Play/App Store build; store screenshots; low-end TV box; phone rebuild
  showing the new privacy screen.
  Next step: 11.1 website when you want it (domain pending). Phase 3 leftovers still open.
- 2026-12-23 — **Domain connected (admin subdomain live).** `onnplayer.com` added to Cloudflare.
  Hostinger nameservers set to `brit.ns.cloudflare.com` and `jason.ns.cloudflare.com`.
  `admin.onnplayer.com` CNAME → Vercel project `xplayer` (DNS only, not proxied).
  *Tested:* public DNS `1.1.1.1` / `8.8.8.8` show Cloudflare NS; Vercel reports configured + cert issued;
  browser opened https://admin.onnplayer.com/login (Admin sign in). Cloudflare zone still showed
  `pending` on the last activation check even though public NS already point at Cloudflare.
  Apex and `www` are unused, reserved for the public website.
- 2026-12-24 — **Live TV 18+ + channel search; name Onn Player (implemented; phone not rebuilt).**
  Live TV now has the same Adult 18+ button as Movies/Series. After the PIN it lists only 18+ live
  packages. Live TV search finds channel names (Sports/Kids on the same screen too). Display name
  is Onn Player in `app.config`, admin env default, and store/privacy texts. App ID and logo unchanged.
  Vercel `NEXT_PUBLIC_APP_NAME=Onn Player` is set (Production / Preview / Development). Live admin
  still shows the old name until the next deploy of this code.
  *Tested:* `flutter analyze` on touched phone files (infos only); `flutter test` adult (6 pass,
  includes live 18+); admin `tsc`. *Not tested:* phone rebuild / device Live TV with a real panel;
  live admin after redeploy.
- 2026-12-24 — **Checked admin `zeeshan@gmail.com` (no new temp password).** Auth account was
  created 2026-11-15 via Add admin. Last sign-in 2026-11-15. Tonight it was re-added as Super Admin
  (active). Add admin on an existing email only grants the role, so the one-time password dialog
  does not appear. Password was not stored in readable form.
- 2026-12-24 — **admin.onnplayer.com: app is up; this Mac’s router still caches old Hostinger NS.**
  Registry and `1.1.1.1` / `8.8.8.8` delegate `onnplayer.com` to Cloudflare. Vercel production
  `xplayer-mx5zbcwcy` is Ready and aliased to `https://admin.onnplayer.com`. Login HTML loads
  when DNS is resolved via Cloudflare (`Sign in · Onn Player`). This LAN resolver `192.168.1.1`
  still answers NS `lunar/solar.dns-parking.com` (TTL ~22h), so local browsers get
  `ERR_NAME_NOT_RESOLVED`. Workaround: open `https://xplayer-sigma.vercel.app` or use DNS `1.1.1.1`.
  *Tested:* dig registry / public / router; curl login via public IP; Vercel inspect aliases.
  *Not tested:* the same URL from a network whose resolver already has the Cloudflare NS.
- 2026-12-24 — **Pushed Live TV / Onn Player; phone APK 6.0.37+146 built (not installed).**
  Commit `c1bf669` on `main`. `flutter build apk --release` in `apps/mobile`.
  APK: `apps/mobile/build/app/outputs/flutter-apk/app-release.apk` (120 MB).
  Label **Onn Player**, package `com.xplayer.app`, versionCode 146.
  No `key.properties` → signed with the local Android debug certificate (same as the 23 Dec APK).
  *Tested:* `aapt` label/version; `apksigner` debug cert. *Not tested:* install / Live TV on a phone.
- 2026-12-23 — **9.5 Notification center (implemented; DB live on xplayer; phone not rebuilt).**
  Migration `20261223000006_inbox` pushed. Table `notification_reads` (RLS own rows). RPCs
  `get_my_notifications`, `mark_notification_read`, `mark_all_notifications_read`. Inbox uses due
  `push_campaigns` from 8.8 (cancelled skipped; guests-only campaigns stay out of the signed-in inbox).
  Existing phone + TV inbox screens now call these RPCs. Admin Notifications copy says messages land
  in the inbox even when Firebase is not set up. Push send stays behind Firebase + the flag.
  *Tested:* `flutter test` inbox parser (1 pass); admin `tsc` + eslint on the notifications page.
  Live REST: anon inbox / reads → 401. Signed-in user saw a targeted campaign (unread 1), mark read
  → unread 0. Test user and campaign deleted.
  *Not tested:* phone / TV rebuild and device inbox; real FCM delivery (Firebase still waiting).
- 2026-12-23 — **9.5 production admin.** PR #4 merged. Vercel Ready
  (`xplayer-59wdbq4ss` → https://xplayer-sigma.vercel.app). Notifications page showed the new inbox
  copy and composer. Sent “Inbox check” to the test admin only. Status Failed: Firebase secret not
  set. The same account’s inbox RPC returned that message (unread 1).
  Next step: 10.1 Analytics.
- 2026-12-23 — **9.4 Coupons / referral codes (implemented; DB live on xplayer; phone not rebuilt).**
  Migrations `20261223000004_coupons` + `20261223000005_redeem_coupon_code` pushed. Tables `coupons`,
  `coupon_redemptions`, `coupon_settings` (RLS on). RPCs: `redeem_coupon`, `get_my_referral_code`,
  admin list/save/settings. Flag `coupons` inserted. Admin Subscriptions: create codes, usage limits,
  turn off, referral settings (off by default). Phone: redeem field + personal code on the existing
  Subscription screen. Same active plan extends; a different active plan is refused.
  *Tested:* `flutter test` coupons (2 pass); `flutter analyze` coupons.dart clean, subscription screen
  infos only; admin `tsc` + eslint on subscriptions files. Live SQL: 3 tables RLS on, RPCs present,
  flag on. Live REST: anon table/RPC → 401. Live redeem as a new user → Basic active; second redeem
  refused; bad code refused. Test user deleted; test codes turned off.
  *Not tested:* phone rebuild / device; TV; referral settings save in the browser.
- 2026-12-23 — **9.4 production admin.** PR #2 merged. Vercel production Ready
  (`xplayer-podtiff11` → https://xplayer-sigma.vercel.app). Subscriptions showed referral settings
  (off) and Create a code. Created `AGENT94TEST` (Basic, 7 days, 5 uses). A new signed-in user
  redeemed it → Basic active; admin list showed Uses 1 / 5. Code then turned off.
  Next step: 9.5 Notifications.
- 2026-12-23 — **9.1–9.3 shipped to production admin.** Branch `phase-9-plans-ads` → PR #1 → `main`.
  Vercel production aliased at https://xplayer-sigma.vercel.app. Signed in as a test admin (2FA on).
  Subscriptions showed 4 plans; granted Basic for 7 days. Ads page: Home banner / Home rail on, empty;
  Add promo dialog opened; save without an image → “Upload a phone image”.
  *Not tested:* promo image upload / save; phone rebuild / device.
- 2026-12-23 — **9.3 Ads & promotions (implemented; DB live on xplayer; not verified on a device;
  admin UI not opened in a browser).** Migration `20261223000003_ads_promotions` pushed. Tables
  `ad_placements` (`home_banner`, `home_rail`) and `ads` (RLS on). RPC `get_ads` (anon + signed-in;
  schedule / country / platform / login / plan). Marketing managers can upload to `app-assets/ads/`.
  Flag `ads` inserted (publish to turn it off). Admin `/ads` (nav ready): placements, image, tap
  action, schedule, targeting, plan keys, daily cap. Phone: promo slides prepended to the existing
  hero carousel; poster rail under it when rail ads exist; cap counted on device. TV not wired
  (paused). No ad SDK. No impression writes.
  *Tested:* `flutter test` ads parser (2 pass); `flutter analyze` on touched Dart (infos only);
  admin `tsc` + eslint on ads files. Live SQL: 2 placements, RLS on, RPCs present, flag `ads` on.
  Live REST: anon `ads` / `ad_placements` → 401; anon `get_ads(android)` → 200 `[]`; bad platform → `[]`.
  *Not tested:* `live_ads_check.py` (`.env.local` still has Vercel `[SENSITIVE]` placeholders);
  admin `/ads` click-through; phone rebuild / device. Next step: 9.4 Coupons.
- 2026-12-23 — **9.2 Payments = manual only** (user). No store billing or checkout. Admin grants stay
  the only way to change a plan. Next step: 9.3 Ads & promotions.
- 2026-12-23 — **9.1 Plans & entitlements (implemented; DB live on xplayer; not verified on a device;
  admin UI not opened in a browser).** Migrations `20261223000001_plans_entitlements` +
  `20261223000002_plan_flag_names` pushed to the linked project. Tables `plans`, `user_entitlements`,
  `entitlement_events` (RLS on). Seed: Free (default, 5/5/5), Basic, Premium, VIP. RPCs:
  `get_my_entitlements`, admin plan save / grant / extend / revoke. Device check-in refuses a *new*
  device over the plan limit; profile create uses the plan's profile cap; `get_app_config` turns off
  flags the plan marks false. Admin `/subscriptions` (nav ready). Phone: loads the plan when signed
  in, Settings → Subscription shows it, plan panel cap on add-panel. Guests unchanged.
  *Tested:* `flutter test` entitlements + backend models + connection manager (31 pass, 1 skip);
  mobile `feature_routes_test` 3 pass; `flutter analyze` on touched files (infos only); admin
  `tsc` + eslint clean.   Live SQL: 4 plans, RPCs present, RLS on. Live REST: anon `get_my_entitlements` → 401;
  anon `plans` → 200 with 0 rows. *Not tested:* `live_plans_check.py` (grant / device
  limit / isolation) — this Mac has no usable Supabase keys in `apps/admin/.env.local` (Vercel
  pull wrote `[SENSITIVE]`). Admin page not clicked; production Vercel not redeployed.
- 2026-12-23 — **Supabase + Vercel CLIs installed with npm (not logged in yet).**
  `npm install -g supabase vercel` → Supabase CLI 3.8.0, Vercel CLI 69.8.0, both on PATH
  under `~/.local/node24/bin`. `supabase projects list` needs `supabase login`;
  `vercel whoami` is logged out. Homebrew install was stopped when you asked for npm.
- 2026-12-23 — **Release APKs built (not installed / not verified on a device).**
  `flutter build apk --release --dart-define-from-file=../../env/app.json` in `apps/mobile`
  (6.0.36+145, 125.4 MB) and `apps/tv` (6.0.36+146, 117.5 MB). No `key.properties` → signed
  with the **debug key** (fine for sideloading, not for Play). Warnings only: Kotlin 2.4.10
  support ending (upgrade to ≥ 2.4.20), `mobile_scanner` still applies KGP.
- 2026-12-04 — **Stalker details on device, faster live links, Start over; stream4k guide fix
  (implemented + unit-tested; not verified on a device).** Direct check of the stream4k line (gentle,
  MAC never stored/printed): API 0.3–0.9 s, links 0.3 s, but video only ~0.1 Mbit/s from their servers
  (our line 33 Mbit/s) → slow starts are the provider. 54/56 channels keep 96–120 h of recordings;
  `get_short_epg` works; the day guide answers under `type=epg` (not `itv` → `false`) — fixed with
  `itv` fallback, learned per portal; `tv_archive` link OK.
  * **Movie details on the phone:** `ProviderMovie.info` (plot, genres, cast, director, runtime) from
    Stalker list rows, stored in new `movies.info` (drift schema 4, `addColumn`); details page reads it
    first — no request, works after restart / offline (33× "movie not loaded" in logs). Xtream path
    unchanged.
  * **Live links:** a portal whose list cmd always fails gets the classic `localhost/ch/<id>_` form first
    (learned once, remembered per portal) — one request per channel instead of two.
  * **Start over:** recorded channels get a replay button on the player's now/next line and on the
    "now" row of the guide sheet → the running programme from its start via the catch-up player.
  * Tested: new `movie_info_test` (store round trip, details with no panel request, Stalker parse),
    stalker live-learning test; data + mobile suites; analyze clean on touched code; lockfile restored
    after build_runner.
- 2026-12-04 — **Stalker fixes from device logs (implemented + unit-tested; not verified on a
  device).** New portal (1767 categories): full download ~45 titles/s, movies start 6–8.6 s, live 3.7 s,
  full logo URLs, EPG 2/8 channels. Fixed: series seasons load 3 at a time (one after another passed the
  30 s limit at ~3 s/request → "episodes unavailable"); an expired session now does one shared re-login
  (4 parallel logins seen); full download logs progress at least once a minute. Catch-up not yet tried on
  the device (guide not opened). Tested: data catalog + providers tests (203 pass), analyze clean.
- 2026-12-04 — **Catch-up (watch past programmes) + log privacy (implemented + unit-tested; not
  verified on a device).** Device logs: the full Stalker download runs (~40 titles/s, 225/539 categories
  in 4 min), channel logos are bare file names (fixed path), EPG 8/8 ok. Found: reply previews in
  uploaded logs carried the Stalker session token and parental PIN → now masked (`ProviderHttp._peek`,
  test `provider_http_peek_test`).
  * **Catch-up:** optional adapter interface `CatchupSource` (`dayGuide`, `resolveCatchup`).
    Xtream: `get_simple_data_table` (whole guide in one reply, cached 10 min; `has_archive`, else the
    channel's archive window) → `/timeshift/{user}/{pass}/{min}/{YYYY-MM-DD:HH-MM}/{id}.ts`. Stalker:
    `get_simple_data_table` per date (≤8 pages) with `mark_archive` → `tv_archive` `create_link`
    `auto /media/<programme id>.mpg`. M3U: none. Repository `dayGuide` (5 min cache) /
    `resolveCatchup`, logs "catch-up guide … N programmes, M recorded" and "catch-up … link ready /
    playing after". Sync logs how many channels have catch-up.
  * **App:** live player's now/next line has a TV guide button (also shown on recorded channels with
    no now/next) → sheet: day chips (today … up to 7 days back, as far as the channel keeps), list
    with now highlighted, recorded past programmes "Watch again" ▶ → `/catchup/:channelId` plays it in
    the existing downloads player UI (same controls: seek, ±10 s, size), streamed straight from the
    panel, one-stream arbiter respected. Admin control: existing feature flag **Catch-up**
    (`catchup`) + EPG flag. Strings EN/AR/UR in `app_locale`.
  * Tested: `flutter analyze --no-pub` (no new issues), data catalog + providers tests (203 pass, new
    `catchup_test`: Xtream/Stalker day tables, archive window, timeshift URL), mobile `flutter test`
    pass. **Untested on a real panel:** whether stream4k records channels — next "check logs" shows
    `live: N channels with catch-up` and the guide/link lines.
- 2026-12-04 — **Stalker full catalog in the app + live count + logos + EPG rows + faster VOD start
  (implemented + unit-tested; not verified on a device).** Device logs (OnePlus, stream4k) showed only
  2907 titles: the sync took a warm-up only and on-demand kinds loaded when opened (by design then).
  * **Full download, on the device** (never to Supabase): after the warm-up, every category of the
    on-demand kinds (Stalker, or panels too slow for whole lists) is read page by page in the
    background lane (live first, then movies/series interleaved), `cache.full_download_parallel`
    (default 3) categories at a time; the panel's request cap still applies (background gets one slot
    less). Rows are updated in place (a category never empties), titles the panel dropped are pruned
    after a complete read (`CatalogStore.pruneCategoryItems`, chunked), resumes a cut-short category
    (`<scope>:full:at`), fresh categories skipped (TTL). Admin: migration `20261204000010`
    (`cache.full_download`, `cache.full_download_parallel`) + Versions & cache fields (they reach apps
    on the next config publish; app defaults on/3). Realistic time: ~14 titles per request, large
    portals ≈ 10–15 min, not 1 min (faster risks an IP ban).
  * **Live title count**: sync bar recounts every 2 s while a sync runs; screens reload every 30 s
    while titles arrive.
  * **VOD start**: "links come from the file list" learned per portal is now remembered across
    restarts (stable hash key in prefs, no MAC) — skips 3 failing create_link calls (~8 s).
  * **Channel logos**: bare file names now resolve to `/stalker_portal/misc/logos/320/<file>` (were
    `/stalker_portal/<file>`); one uploaded line per session with the logo shapes.
  * **EPG in live rows**: channel rows show what is on now (stored guide first, else one panel request
    at a time, 350 ms apart; rows scrolled away leave the queue). One uploaded EPG outcome line per
    session. Stalker "movie not loaded" after restart is now a quiet log.
  * Tested: `flutter analyze --no-pub` (no new issues), data `test/catalog` + `test/providers` all
    pass (new: full download pages/count/fresh-skip, no-wipe + prune, prune chunks, logo urls), mobile
    `flutter test` all pass, admin `tsc --noEmit`, migration pushed. **Next:** user installs the new
    build → "check logs": `sync … full download`, logo-shape line, EPG outcome line, VOD link time.
- 2026-12-04 — **8.8 Push (FCM) (implemented + backend live-tested; delivery untested: no Firebase
  project yet).** Migration `20261204000009`: `push_tokens` (one per install, guests too; RLS on, no
  policies; RPC `push_register` / `push_unregister` for anon + users, links the account when signed
  in), `push_campaigns` (admin read via `notifications.read`; writes only via `admin_push_create` /
  `admin_push_cancel` with audit; `admin_push_estimate`), service-only `push_claim` / `push_targets` /
  `push_finish`, setting `push.enabled`. pg_cron + pg_net enabled: `push-due` each minute calls the
  sender only when a campaign is due (URL + cron secret in Vault: `push_send_url`, `push_cron_secret`;
  function secret `PUSH_CRON_SECRET`); `push-cleanup` daily (tokens unused 270 days, campaigns > 1 year,
  stuck senders). Edge Function `push-send` (deployed, `verify_jwt=false`): cron secret or admin with
  `notifications.write`; FCM HTTP v1 with the service-account JWT, 20 at a time, retries 429/5xx,
  deletes dead tokens, 120 s budget; without `FCM_SERVICE_ACCOUNT` it marks the campaign failed with
  a clear message. Admin **Notifications** module (nav ready): compose (title, message, opens
  /page or https link, image, who: everyone / signed-in / guests / one account, devices, countries,
  now / later), Count devices, list with status + delivered / failed / removed, Cancel, live via
  Realtime; banner when Firebase is not connected. App: `firebase_core` + `firebase_messaging`;
  `FcmPush` initialises Firebase from `FIREBASE_*` in env (no google-services.json; builds without
  them = no push), registers the token (≤1/day, on refresh, on sign-in/out), foreground → app tray,
  tap → admin's route (router guards apply) or link; admin switch off → token dropped. Manifest:
  default channel `app_general` + small icon. Lockfile: only new packages added (share_plus,
  firebase). Tests: `live_push_check.py` 28/28 (guest + account register, validation, token move,
  nobody reads tokens, estimates by platform / country / audience / user, admin-only create, bad link
  refused, cancel + audit, sender RPCs service-only, function auth, send now → "not set up" status,
  409 on resend, **real cron → Vault → pg_net → function path**, unregister rules);
  `fcm_push_test.dart` 2/2; render check /notifications + /customization/versions as a temp admin.
  Milestone: mobile `flutter test` 64 pass (+1 skipped), data 490 pass (+7 skipped), admin lint +
  typecheck + build OK. Not verified: a real push on a phone (needs Firebase), iOS (needs Mac + APNs).
- 2026-12-04 — **8.7 Live app (implemented + live-tested; untested on a device).** Migration
  `20261204000008`: the database sends Realtime *broadcast* messages (statement-level triggers, no row
  data, a failed send never fails the write): public topic `app-config` on a config publish
  (`config_versions` insert) or a `feature_overrides` change; private topic `user:<uid>` on own
  `user_library` / `account_profiles` / `user_devices` changes (devices only on new / rename / sign-out,
  so check-ins don't loop). RLS on `realtime.messages`: a user reads only `user:<own id>`. Setting
  `app.live_updates` (default on, public). App `LiveUpdates`: config message → config refresh after a
  random 0–4 s; library → sync in 1 s; profiles → reload profiles + Kids PIN; devices → forced device
  check-in (a device signed out elsewhere signs out within seconds) + Devices list refresh. Channels
  closed in background, reopened on resume; admin switch off → periodic checks only. Admin: Versions &
  cache → "Live updates" switch. Tests: `live_app_live_check.py` 11/11 (guest joins config topic,
  override → message, library / profiles / new device / sign-out → messages, plain check-in → none,
  other user and anon hear nothing, payload = kind only); `live_updates_test.dart` 2/2; analyze clean on
  touched files (old infos remain); admin tsc OK.
- 2026-12-04 — **8.6 Devices + security for app accounts (implemented + live-tested; untested on a device).**
  Migration `20261204000007`: RPCs `device_rename_mine` (≤40 chars), `device_revoke_others_mine(keep)`.
  App `CloudDevices` (list own `user_devices` rows, rename, revoke, revoke others + Supabase
  `signOut(scope: others)`, change password = check current via sign-in, then `updateUser`).
  `SessionController` devices/password methods take the cloud path for app accounts (old login
  untouched). Settings: Devices + Security rows shown for app accounts; Security hub shows Change
  password (route `/settings/security/password`, screen existed but was unrouted) + Devices; MFA and
  Sessions stay old-login only. Revoking this device signs out here; a revoked device signs out at its
  next check-in (instant with 8.7). Tests: `live_my_devices_check.py` 11/11 (anon refused, rename own
  only, no direct writes, revoke → check-in says revoked, revoke-others keeps this device, other user
  untouched); `cloud_devices_test.dart` 1/1; analyze clean on touched files; admin types regenerated,
  tsc OK. Admin: Devices module already covers it. Not done: MFA (TOTP) for app accounts — later ticket.
- 2026-12-04 — **Fix: Stalker "subscription expired" on stream4k (implemented + unit-tested; untested on a device).**
  Device logs (LE2110, v6.0.36+145): profile OK (`status=0, blocked=0`), then `expired`. Cause:
  `account_info.end_date` = `"12.07.2026 (3 days)"` is month.day (7 Dec), but `_parseLooseDate` read it as
  12 July → in the past. `parseExpiry` now treats a dotted date with both parts ≤ 12 as ambiguous: an
  unambiguous field wins (here `expire_billing_date 2026-12-07 14:22:22`), else the "(N days)" hint picks
  the reading, else day.month as before. Unambiguous formats unchanged. Test: `stalker_adapter_test.dart`
  27/27 (+1 case), `flutter analyze` clean. Line checked live: active, plan "Everything With 18+", expires 2026-12-07.
- 2026-12-04 — **8.5 Account deletion + data export (implemented + live-tested; untested on a device).**
  Migration `20261204000006`: RPC `account_export()` (signed-in only) → account, `kids_pin_set` (never
  the hash), profiles, library, devices (without `user_id`/`revoked_by`). Edge Function `account-delete`
  (deployed, `verify_jwt=false`, checks the token itself): password checked again via Auth (429 →
  rate_limited), admin accounts refused (409, removed in the admin panel), deletes `app_logs`, writes an
  `audit_logs` row (`account_self_delete`, no personal data), deletes the auth user → every user table
  cascades. App: Settings → account row opens a sheet: Sign out / Download my data (JSON file → share
  sheet, `share_plus`) / Delete account (password sheet, error per case, signs out locally). Strings in
  `AppCopy` (en/ar; ur = en for now). Tests: `live_account_delete_check.py` 21/21 (device check-in, anon export refused,
  export own-only and without the PIN hash / admin ids, no-session 401, wrong password 403, admin 409,
  delete removes auth user + library, profiles, PIN, devices, profile, logs; audit row; other user
  untouched); `account_data_test.dart` 2/2; `flutter analyze` on touched files clean. Admin: nothing new
  to control (deletion is a user right); audit rows show in Audit.
- 2026-12-04 — **8.4 Profiles on the app account (implemented + tested; untested on a device).**
  Migration `20261204000004`: `account_profiles` (own rows readable, writes only via RPCs
  `profiles_list` / `profile_create` / `profile_update` / `profile_delete`; main profile made on first
  list, can't be deleted; limit = admin setting `account.max_profiles`, default 5, locked per account
  so two phones can't pass it); Kids PIN `account_parental_pins` (bcrypt hash, no policies, RPCs
  `parental_pin_status|verify|set`; set/remove needs the account password; 5 wrong PINs/passwords →
  15 min lock); library per profile: `user_library.profile_key` ('' = main = the existing library, so
  current users and old app versions are unchanged) in the primary key; `library_push/pull` take
  `p_profile`. `20261204000005`: Users list shows the profile count. App: the existing profile screens
  (select / manage / edit / Kids PIN) now work on the Supabase account (`CloudProfiles`, errors mapped
  to the codes the screens already show); one profile → used without asking, several → picker first;
  list cached for offline start; `ProfileScope` switches the local library (`LibraryStore(scope:)`,
  main keeps the old keys) and the account sync. Settings shows Profiles for app accounts. Admin:
  "Profiles per account" on Login & panels. **Tested:** `live_profiles_check.py` 32/32 (isolation,
  RPC-only writes, limit, main protected, avatar format, library per profile incl. old-style calls,
  PIN hash unreadable, wrong password, lockout), `live_library_check.py` + `live_users_check.py` pass,
  data `test/local` 10 pass (3 new), mobile suite 55 pass + new `cloud_profiles_test` 2 pass, admin
  tsc + lint pass, `flutter analyze` no new issues. **Not tested on a phone.**
- 2026-12-04 — **Admin: light/dark theme, live pages, faster tab switching (user request).**
  1. **Theme:** light theme tokens in `:root` (same design on `#f3f2f7` with white panels), dark
     stays in `.dark`; `next-themes` (default dark, + light / system, saved per browser);
     3-way switch in the top bar (`theme-toggle.tsx`), 220 ms View Transition cross-fade. White
     hairline classes became the theme overlay colour `ov` (`ring-ov/[0.05]` etc).
  2. **Live data:** migration `20261204000003` publishes 17 admin/config tables to Supabase
     Realtime (not catalog, not user-owned tables: DELETE events aren't RLS-filtered).
     `live-refresh.tsx` in the top bar subscribes and re-renders the page in place
     (`router.refresh()`, debounced 0.7 s); a 20 s refresh while the tab is visible covers users
     and devices; catch-up when the tab is shown again or goes back online. Badge: Live /
     Updated / Connecting / Offline. Timings in `src/config/live.ts`.
  3. **Speed:** measured from here: each Supabase call ≈0.2 s (DB time is a few ms; outliers
     show ~16 s of DB time in total since the stats were reset), with random gateway spikes of 1.5–8 s. Tabs already opened now paint
     instantly from the browser cache (`experimental.staleTimes.dynamic = 300`), then refresh.
     First visit to a tab still needs one server round trip (skeleton shows at once). Next option
     if needed: `"use cache: private"` page data so `<Link>` prefetches include the data.
  **Tested:** migration pushed (17 tables published); live Realtime check with a temporary aal2
  super admin: INSERT delivered in 0.7 s (first attempt right after the push got no event);
  `tsc`, lint, build pass; `next start` + render check of `/` and `/users` as a temp admin (theme
  switch + Live badge rendered). **Not checked in a real browser** (theme look, live badge
  turning green, refresh feel).
- 2026-12-04 — **Admin UI refresh, part of 12.1 (user's reference image + taste-skill motion rules).**
  Dark canvas `#050505`, near-black rounded cards (28px), violet primary `#9b5cf6`, lavender
  selected pill, yellow `--brand-gold`, plum card gradient, one violet→amber highlight gradient,
  Lexend font. All tokens are in `globals.css` (`.dark`), with no colours hard-coded in screens
  except the app-theme previews. Floating rounded sidebar (lavender active item, collapsible
  groups, pulse dot on the clicked link while its page loads via `useLinkStatus`, account + sign
  out in the footer); top bar with search, bell and avatar. Shared ui (button / card / input /
  dialog / menu / sheet / table) restyled. Motion: `(dashboard)/template.tsx` plays a 260 ms
  fade + 8px rise on every page change; hover 150 ms / out 120 ms / press 90 ms; transform and
  opacity only; off with reduced motion. Dashboard rebuilt: week chips (this week lavender),
  server-SVG area chart with a dashed yellow running average, features ring, catalog bars, matches
  card. Rail with Activity / Numbers tabs, rows with badges, and the gradient "+N new users"
  card. Login restyled. **Tested:** `tsc --noEmit`, `npm run lint`, `npm run build` pass (after
  `next typegen`); the compiled CSS contains the token classes. **Not checked in a browser yet.**
  **Pass 2 (all other pages):** shared `.panel` (card + 5% ring) and `.field` (rounded native
  select with chevron) classes in `globals.css` replace the old bordered `bg-card/60` cards and
  pill selects on every page. Rounded table and toolbar; publish bar (plum with a violet ring
  when there are unpublished changes); plum stat cards on Users / Devices; lavender for selected
  chips and the login-policy choice; bigger badges and switch; dialogs use the shared 28px corners.
  New `AuthShell` for sign-in, 2FA and no-access. **Tested:** `tsc`, lint and build pass.
  **Not checked in a browser.**
- 2026-12-04 — **Background loading, auto-reconnect, stream4k request cut (user request).**
  Remote logs are kept 7 days (`diagnostics.log_retention_days`), so the stream4k logs of 24 Nov
  were gone; worked from what they showed then (~70 "opened movie:cat:X: page 1, 0 titles" in 15 s).
  1. **Background:** minimizing no longer cancels a running sync (admin `cache.sync_in_background`,
     default on, migration `20261204000002` pushed). Android: new foreground `SyncService`
     (type dataSync, progress notification "Updating your channels and titles…", wake + Wi-Fi lock
     ≤30 min), started from Dart when a sync starts (app in foreground), stopped when it ends.
     New runs still don't start while minimized.
  2. **Auto-reconnect:** new `NetworkWatch` (data). A "Failed host lookup / network unreachable"
     failure = phone offline: no retries, the sync stops as "stopped (phone offline)" (no failed
     categories, **no 30-min panel cooldown** — that was wrong for a phone outage), then DNS checks
     every 3→20 s (nothing is sent to the panel). Back online → sync continues, screens reload,
     failed category rows load again, a failed player reopens (`_onNetworkBack`), all in the same
     screen. The player also asks NetworkWatch when it fails (`suspect(host)`).
  3. **stream4k (series inside VOD):** categories found empty for a kind are stored and hidden
     (`emptyPagedCategories`, kept `cache.catalog_ttl_hours`), not asked again on each start;
     Movies and Series share one page request (10-min page cache in the adapter, VOD-mode only —
     portals with a series section unchanged).
  Rate limits: no new panel traffic — reconnect checks are DNS only; existing 429 pause, cooldown,
  backoff unchanged. Tested: data suite 486 pass (new: NetworkWatch ×4, offline sync, empty paged
  category over restart, shared VOD page, old-layout unchanged); `flutter analyze` on the touched
  app files: no errors. Kotlin service **not compiled here** (needs the Mac/Android build).
  **Untested on a device.**
- 2026-12-04 — **"Data gets stuck until the app is swiped away" (user report + logs 24 Nov–4 Dec,
  Pixel 8, World 8K: 189k movies = 73.6 MB, 51k series = 71.7 MB, 53k live = 20 MB, one request each):**
  causes found in the logs/code and changes:
  1. Sync cancelled by "app in background" kept running its whole-list download, saved all 292,952
     titles, then ended **"stopped"** → screens only reloaded on "done" → lists stayed empty until a
     restart. Now: any end of a run reloads screens; whole-list plans reload after each list; coming
     back to the foreground takes the cancel back (`CatalogSyncer.resume`), so the run ends "done";
     "stopped" only when work was really left (`interrupted`).
  2. The UI thread did heavy work on every huge reply: the log preview ran a regex over the whole
     73 MB text, and 189k titles were built on the UI thread. Now the preview reads the first 400
     chars, and Xtream lists are decoded **and parsed** in an isolate (`ProviderHttp.getParsed`).
  3. Every return to the app re-asked the 3 category lists (4 runs in one minute in the log). Now an
     automatic run within `cache.resync_gap_min` (default 30, admin Versions → Cache; migration
     `20261204000001_resync_gap` pushed) after a full sync asks the panel nothing; refresh ignores it.
  Not changed: the 73 MB download itself (Xtream has no paging); on a weak network it took 112 s and
  was cut ("Connection closed while receiving data", then DNS failures = phone network dropped).
  Tested: new sync tests (cancel taken back → done; cancel after last list → done; resync gap;
  stopped run not counted), getParsed test; data suite 477 pass, 1 fail = `adult_test` "normal
  screens" (fails the same without these changes: background home task outlives the test DB).
  Admin tsc not run (no node_modules on this PC). **Untested on a device.**
- 2026-11-24 — **stream4k round 4 (Pixel 8 logs 24 Nov):** movies now **play on a real device**
  (496510, 494502 — "playing after ~12 s"); the link came from `/media/file_<id>.mpg` after
  2–3 "nothing_to_play" create_link calls (~2.5 s each, ~7.7 s to link). Change: once the file
  list gives the link on a portal, the adapter asks the file list first for later movies and
  episodes (`_filesFirst`, per connection); portals where the usual commands work never switch.
  Tested: stalker tests (new "learnt portal" case + fresh-adapter order unchanged), provider tests 109
  pass. Untested on device. Episode playback: no episode opened in these logs — still unverified.
  Seen, not changed: `movie details … unavailable: movie not loaded` (Stalker details need the
  in-memory list after an app restart; the title still opened and played in the same session).
- 2026-11-23 — **stream4k round 3 (logs 22 Nov):** series episodes now load ("1 season, 4 episodes").
  Fixed: Stalker episode ids ("season#n") lost everything after "#" when opening the player ("? 158725
  not found") — all 16 player links now encode the id (affected every Stalker portal). Movies: file rows
  have no cmd (fields id, video_id, url, protocol…) → "/media/file_<id>.mpg", then the file's direct url.
  429 pause logged once (in-flight requests logged ~30 lines). Tests: providers 108, mobile 55; analyze
  no errors. Untested on the device. Spicetv answered 429 (panel limit) — pause worked.
- 2026-11-23 — **Screenshot protection → admin setting:** it was read from the old server (gone) so it
  was stuck on. Now `player.screen_protection` (Versions → Player, default on; migration
  `20261123000001`), app follows the published config; dead old-server refresh removed. Analyze/tsc OK.
- 2026-11-19 — **stream4k round 2 (new build's logs):** series now listed (detection works) but "0
  seasons, 0 episodes"; movies: `create_link` → `error "nothing_to_play"` for the own cmd and
  `/media/<id>.mpg`. = newer Ministra (seasons → episodes → files via the vod module). Added as
  fallbacks after the old path: series seasons via `type=vod&movie_id`, episodes per season when seasons
  carry no numbers, "nothing_to_play" → the title's file list (movies + episodes); empty stored episode
  lists are fetched again and never saved; unreadable replies log their field names. Tests: fake portal
  for both shapes; providers + catalog 177 pass. Untested on the device.
- 2026-11-19 — **stream4k movies didn't play** (Pixel 8 log: 8× "panel link failed: badResponse"; live
  played as .m3u8). Movie/episode links now: the title's own cmd first (unchanged for working portals —
  test checks one request), then the standard Ministra `/media/<id>.mpg`; links with an empty stream id
  are refused; an unusable `create_link` reply logs its shape (never the link). Tests: providers 106.
  Untested on the device (the exact reply wasn't in the uploaded logs).
- 2026-11-19 — **Stalker portal with series inside VOD (stream4k, from device logs):** portal at
  `/stalker_portal/server/load.php` (found by the endpoint probe), login OK, live OK; series section
  empty ("series: 0 categories") and many movie categories "0 titles" = older Ministra layout (series
  are VOD entries with `is_series`, episodes in the entry's `series` list). Added as a **detected
  fallback** (user rule: old working providers must not change): empty series section → series read
  from the movie categories, episodes saved from the entry (no extra request), season 1 (title digits
  never read as a season); in that mode only, a page without the wanted kind ends the category (no
  scanning). Poster paths made absolute for both (relative `screenshot_uri` showed no image). Browse
  screens hide categories that came back empty (≤3 automatic extra batches). Tests: Stalker 20 (both
  layouts), data/mobile suites. Untested on the device.
- 2026-11-19 — **Fast & gentle catalog (user go: E → C1 → B1 → A1 → D1)**, after 3 days of device logs
  + web research (OTT Navigator changelog, Xtream/Ministra docs, open-source players). Implemented +
  unit-tested, **untested on a device**:
  E — 429/403 pause per panel host (logs: ~55 requests after a 429 on a Pixel 8, ~25 after a 403);
  Home background details 15 → 5. C1 — Stalker categories page by page (`PagedLists`,
  `PagedCategory`; was ~100 requests per category, all at once). B1 — first-answer wait + "reply
  stalled" limit instead of a 20 s total (whole lists 60 s, `providers.list_timeout_ms`); movies,
  series, live whole lists in parallel on mid/high devices; one DB transaction per list; Home refreshes
  when the first list is saved. A1 — metadata only for Home rails + opened details. D1 — live 6 h /
  VOD 24 h, refresh-button pause. Migration 028 pushed (4 settings; reach apps after Publish — app
  defaults are the same). Tests: data 460 (new: pause ×2, stalled/slow reply, paged ×4, parallel lists,
  live/VOD TTL), mobile 55 pass; admin `tsc` NOT run (no node_modules in c:\dev\xplayer\apps\admin).
- 2026-11-15 — **"Movies not showing" (Xtream World 8K line), from device logs:** the whole-list
  `get_vod_streams` timed out 3× (20 s each) and once came back **empty after 22 s** → the sync saved
  0 titles into all 447 movie categories and marked them synced → opening a category skipped the panel
  ("synced, really empty"). Fixed: an empty whole-list answer for a panel with categories is a failure
  (nothing saved/marked); a whole-list timeout/empty answer switches that kind to "load when opened"
  for 7 days (scope `panel:slow_bulk:<kind>`, no more 20 s list requests); opening a category that is
  empty on the device asks the panel once per session even if marked synced (repairs phones already in
  this state). Tests: 3 unit; data 451 pass. **Verified on device:** live channels (5) and a series
  episode play from the Xtream panel (link ≤3 ms, playing in 2–7 s).
- 2026-11-15 — **Device logs (Phase 7 build):** **verified on a real device (LE2115, Stalker):** panel
  playback — 3 movies (one 18+) link 0.3–0.5 s, playing in 4–6 s; Live categories load when opened
  (Stalker + Xtream); panel PIN + XPlayer PIN. Fixed from the logs: "setState during build" crash in
  See All (load-more now after the frame; the router GlobalKey / pop crashes followed it); Live screen
  listeners after the frame; repository no longer rebuilt on 18+ unlock/hide (was: Home reload + ~15
  series fetched again per toggle) and one cached `adultView()` (18+ movie list of 2,518 was downloaded
  twice); poster/plot arrivals refresh screens ≤1× per 30 s (Home reloaded every 5–10 s); overflow with
  the keyboard open on Movies/Series (header rows hidden while typing) and in the player Details sheet
  in landscape (scrolls). Not yet seen in logs: series episode / live channel playback, EPG.
- 2026-11-15 — **Adult view (user's fix, merged):** after the PIN, Movies/Series show **only** the 18+
  packages (`adultView()`); "Hide 18+" brings the normal list back (replaces "inline among the others").
  The user replaced `panel_catalog_repository.dart`, `adult.dart`, `catalog_browse_screen.dart`; the
  Phase 7 methods (resolvePlayback, liveGuide, movieInfo) were re-added on top of the user's file.
  Tests: data catalog 61 + mobile 55 pass, analyze no errors.
- 2026-11-15 — **Phase 7 (phone)**: 7.6 panel playback, 7.1 admin Home sections, 7.2 panel EPG + Live
  reload, 7.3 movie info from panel/global cache, 7.5 word search, 7.8 Supabase sports (migration 027
  pushed), 7.9 Settings cleanup. Details in the Phase 7 section. Not yet run on a device.
- 2026-11-15 — Device logs round 3: **data IS stored locally** (Home read 40/40/10 from the DB, even
  before the sync ended) — the **Movies/Series screens loaded their category list once**; opened before
  the sync saved anything they stayed empty. Fixed: browse screens reload quietly (no spinner, rows
  kept) when synced data arrives — only 3× per sync (categories saved, 50 %, end) — or when the 18+
  view changes. Also: Stalker live → on demand (`get_all_channels` timed out 3× on the user's
  portal); bulk Xtream allowed for huge panels on mid/high-tier devices (low tier keeps ≤200
  categories); metadata requests **wait until the sync ends** (then only titles missing from the cache
  are sent); Home-details skip panels without a per-movie details call (Stalker); sign-out crash ("ref
  after dispose") fixed; **Adult**: confirmed the user's 18+ category 382 is a *movies* category →
  Adult button on Movies too; after the PIN the 18+ categories appear **in the same screens** among the
  others (repository `includeAdult`), button toggles "Hide 18+", re-locks on background / 30 min.
  **Bottom progress bar** (`CatalogSyncBar`, above the nav bar): "Loading catalog 45% · N titles",
  "Catalog up to date · N titles", "Panel not answering", refresh button (forced sync).
- 2026-11-15 — **Stalker device run on another network** (logs): connected (https refused → http), adult
  panel PIN works (`unlock ok (panel PIN)`), but movies/series stayed empty — the sync did all 921 live
  genres first on a 3–7 s/request portal (paged 14/page) ⇒ >1 h before the first movie. User asked:
  "home first, then movie titles, series, live, then details; user requests first; minimum requests;
  handle new network blocks". Done:
  * **List strategies per panel type** (`ProviderCapabilities.lists`): Xtream `bulkIfSmall` (≤200
    categories → ONE request per kind, split into categories on the phone), Stalker live `bulk`
    (`get_all_channels`), Stalker VOD `onDemand` (warm-up + on open), M3U `bulk`.
  * **Order**: Home warm-up (bulk kinds, or the first 2 movie / 2 series / 1 live categories) → movies →
    series → live. Details: Home items only, one at a time in the background (`[PANEL] home details
    ready`); everything else on open (priority). Whole-catalog details = 1 request/title (14.7k Neo,
    187k trial) → would get the line blocked, so not done.
  * **Open an unsynced category ⇒ fetched now** with priority (deduped), then stored.
  * **Block handling**: panel not answering / refusing ⇒ background sync paused for
    `cache.sync_cooldown_min` (30, migration 026), kept across restarts; success clears it; force ignores.
  * Screens refresh every 25 synced categories; crash logs keep source file paths.
  *Verified live (Neo, full catalog):* **8 requests** (was ~300): 14,703 movies + 10,064 series + 2,958
  live in 34.5 s, saved into 90/95/113 categories. Tests: data 150 (budget 4, on-demand 1), mobile 53.
  Stalker portal not re-testable from this PC (provider not answering this IP).
- 2026-11-15 — **Adult 18+ section (user request)**: data — `AdultClassifier` (whole words, so Sussex/Essex
  are fine; Arabic too), adult flags parsed (Xtream `is_adult`, Stalker `censored`), Stalker
  `parentalPin`, DB schema v3 (`adult` on categories/channels/movies/series; adult categories mark
  stored items, no re-sync), every normal query hides 18+, `PanelCatalogRepository.adultView()` /
  `hasAdult()`, `AdultPinLock` (panel PIN or XPlayer PIN). Phone — "Adult 18+" button at the top of
  Series (only if the panel has 18+ series and admin allows), PIN sheet (kids-PIN look), the existing
  browse screen fed by the 18+ view, lock on background, cleared on sign-out. Admin — migration 025
  `content.adult_section` + `content.adult_keywords`, Versions → "Adult content" card, list editor
  for `string_list` settings. Tests: data 428 (adult 5 + PIN 5), mobile 53 (adult 4), admin tsc 0.
  Live on Neo: 113 live / 90 movie categories → 0 marked; 95 series → 1 ("مسلسلات كرتون للكبار
  مترجمة", via "للكبار"). Trial line (likely real XXX) not reachable from this IP right now.
- 2026-11-15 — **Device check of Phase 6 via remote logs** (OnePlus, trial line) → found + fixed:
  1. *Series episodes / details timing out*: from 11:31 the provider stopped answering this home IP
     entirely (login too; PC also times out) — our full sync (~1,750 category requests, repeated per
     app start, 2 parallel, no pause) tripped its flood protection. Fixes: sync 1 category at a time,
     300 ms apart (admin `cache.sync_gap_ms`, migration 024; parallel default → 1), back-off after
     failures; **priority lane** in `ProviderHttp` (details / episodes / guide / play links jump the
     queue, one slot kept free, background drops to 1 while the user waits, no retries = fail fast);
     series details fetched once even when seasons + episodes ask together; failed movie details no
     longer cached as "none"; http-only hosts remembered across starts (blocked https otherwise times
     out every start). *Verified live on Neo:* opening a series + movie while a forced sync runs →
     25 episodes + details in **570 ms**, sync 3,365 items 0 failed.
  2. *TMDB flood*: 30+ parallel metadata calls → 60–77 s each. Fix: one app-wide metadata queue (≤2
     calls in flight, titles deduped). *Verified live:* 20 titles in 2.9 s, then 0.7–1.5 s.
  3. *Home reload storm* (~20 loads / 3 min): repository rebuilt on every artwork arrival. Fix: the
     repository stays per main panel; only the lists refresh on new content.
  4. *Crashes*: duplicate Navigator page key → GlobalKey error. Router now refreshes only when routing
     inputs change (panel yes/no, signed in, auth policy). RenderFlex overflow 8.7 px — crash logs now
     carry the widget/file, to locate on the next run.
  Tests: data 135 (provider + catalog, incl. priority lane, metadata queue, pacing), mobile 49, admin
  tsc 0 errors. The trial line can't be re-tested now (provider not answering this IP).
- 2026-11-15 — **Phase 6 complete** (6.3 metadata on demand + 6.4 panel-backed screens), verified live end to
  end with Neo + metadata-tmdb. Next: device check via remote logs, then 7.6 player.
- 2026-11-15 — **First check via remote logs (OnePlus LE2115):** `[BACKEND] ready (from bundled env/app.json)`
  ⇒ automatic Supabase config works on the user's Mac. Sync on the trial line: 921/447/388 categories,
  run 1 = 9,375 items in 47 s, 0 failed, stopped; run 2 skipped 200 fresh categories and continued
  (resume verified on device). No ERR/CRASH. Fixes: routine sync request successes no longer uploaded
  (`Diag.panelQuiet`; only errors, logins, >3 s or >5 MB replies), `[SYNC]` progress every 100
  categories, "stopped" now says why (app in background / panel removed). Data tests 117 pass.
- 2026-11-15 — Admin checks finally run (node_modules installed): `next typegen` + `tsc --noEmit` **0 errors**
  (covers Users page 5.7, Panel connections / Diagnostics / Cache cards, toolbar), `eslint` on changed
  admin files clean. Note: run `npx next typegen` before `tsc` on a fresh checkout (PageProps/LayoutProps).
- 2026-11-15 — **Remote app logs** (user request: "test by reading the logs the app shares"):
  migration 023 `app_logs` + `log_app_events` (anon/auth RPC: on/off switch, ≤100 lines/batch, field
  checks, flood guard 600/10 min/device, auto-prune by `diagnostics.log_retention_days`); read only
  with `support.read`. Phone `core/remote_logs.dart`: `Diag.event`/`Diag.err`/crashes → buffered from
  start-up, uploaded every 8 s + on pause; random install id (not hardware); scrubbed (test).
  Admin: Versions → Diagnostics card. Reader for me: `apps/admin/scripts/read_app_logs.py`.
  *Tested:* live DB 11/11; upload→read→delete self-test; data 98 provider tests; mobile 49.
- 2026-11-15 — Device round 2 (user builds on **another PC**): M3U link `get.php?username&password` →
  https refused → http **884** (provider blocks playlist download for every client; checked VLC /
  Smarters / okhttp). Fix: a refused `get.php` M3U link that carries username+password is connected as
  the same line via **Xtream** automatically (`xtreamFromPlaylistUrl`, ConnectionManager). **Verified
  live** with the user's exact link: 884 → Xtream over http → active, live categories load. Accounts:
  "not available" = no Supabase settings in that build — `env/app.json` is git-ignored so it isn't on the
  other PC. Now: Android build copies `env/app.json` → `apps/mobile/assets/config/app_env.json`
  (git-ignored, Gradle task `copyAppEnv`), `Backend` uses dart-define first, else that bundled file ⇒
  plain `flutter run` works **once env/app.json exists on that PC**. **Verified live:** real sign-in /
  wrong-password / sign-out through `SupabaseAccountAuth` (temp user, deleted). Register back button
  crash ("nothing to pop") fixed. Tests: data providers 97/97 + live, mobile 47/47 + 3 new.
  **Not verified here:** the Gradle copy task (this PC has no Android SDK) — first run on the build PC.
- 2026-11-15 — Device logs (user): **Xtream works**; **M3U failed: `https://pro.business-cloud-8.ru/get.php`
  → Connection refused** (no https on that host). Fix: `ProviderHttp` retries an https panel URL once
  over http when https is refused / TLS fails, remembers the host, stream URLs follow (Xtream / M3U /
  Stalker). 3 tests. Account "can't reach XPlayer": Supabase answers normally from PC
  (`invalid_credentials`); added `[BACKEND]` (configured? init ok?) and `[ACCOUNT]` (real Supabase error
  code / exception) logs + a separate message when the build has no backend ("Accounts are not
  available in this version") instead of "no internet". Likely cause: app run without
  `--dart-define-from-file=../../env/app.json` — to confirm from the user's `[BACKEND]` line.
  Data 94/94 provider tests, mobile 47/47.
- 2026-11-15 — Settings → Sign out now = device sign-out: removes all panels (+ sealed credentials,
  + their local catalog), signs out the app account (also offline), clears old tokens, leaves demo →
  **Choose your panel**. All old `/auth/welcome` jumps → `/connect`. Tests: `sign_out_test.dart` 2.
- 2026-11-15 — Step 6.1 done: local catalog DB (Drift) + store; 60k movies write 1.3 s / read 3 ms.
- 2026-11-15 — **First real-device run (OnePlus LE2115, Android 14, user):** Stalker connects; Xtream and
  M3U fail with "network" (no detail). PC → same servers OK (Neo HTTP 200, trial HTTP 200), cleartext is
  allowed in the Android config ⇒ cause unknown yet. Added `[PANEL]` logs (`Diag.panel`): every panel
  request (host/path/action, status, ms, size, first chars of reply) + the real network error
  (host lookup / refused / reset / TLS / timeout), the form input as understood (no secrets), Xtream
  refusal reasons (fields only), M3U parse summary, Stalker endpoint/profile; credentials masked
  (tested). Old backend logs (`[API]`, `[TokenStore]`, `[ApiEndpoints]`, `SPORTS_DATA`) off by default
  (`DiagConfig.legacyBackend`). Provider tests 90/90. Waiting for the user's `[PANEL]` lines.
- 2026-11-15 — Step 5.7 done: optional account (phone) + admin Users page + migration 021 (live 22/22); mobile 45/45; admin tsc not run (disk). TV paused by user.
- 2026-11-15 — Step 5.6a done (phone): Choose your panel → form → Connect → Home, My panels; 9 new tests, mobile 35/35.
- 2026-11-15 — Step 5.5 done: connection manager + sealed credential store + device MAC; 85/85 provider tests.
- 2026-11-15 — Step 5.4 done: Stalker adapter; live MAG line verified incl. playable live/movie/episode links. 71/71 offline tests.
- 2026-11-15 — Step 5.3 done: M3U parser/adapter, UTF-8 + 884 fixes, live tests opt-in; trial line measured (57k live / 187k movies / 50k series ⇒ per-category sync in Phase 6). Neo IP-blocked this PC after heavy probing.
- 2026-11-15 — Step 5.2 done: Xtream adapter + real Neo fixtures; 40/40 tests incl. live Neo run. Neo test account expires 2026-11-21.
- 2026-11-15 — Step 5.1 done: provider engine interface/models/HTTP/mappers + 21 tests; admin Panel connections card (tsc not run).
- 2026-11-15 — Browser preview of the mobile app: added `apps/mobile/web/`; split mpv FFI code into `mpv_native_ffi.dart` + web stub (conditional import); browser HTTP client in `api_client.dart`; web guard in `network_diag.dart`. Tested: app starts in Chrome (user ran it). Not a device result.
- 2026-11-14 — Phase 0 done (planning files only, no code). Untested (nothing to run).
- 2026-11-14 — Step 1.1 done: admin scaffold + Supabase folder in `apps/admin`; build + redirect smoke test pass.
- 2026-11-15 — Steps 4.3 + 4.4 done: feature switches, route guard, update + maintenance gates, remote logo; phone 26 / TV 51 tests.
- 2026-11-15 — Steps 4.1 + 4.2 done: Supabase client + cache-first remote config in both apps; 7/7 tests incl. live server.
- 2026-11-15 — **Phase 3 complete**: Banners, Top 10, flag exceptions, Sports, publish history + rollback; full milestone checks green (build + 144/144 live).
- 2026-11-15 — Step 3.5 done: Home builder (types/sources/layouts, picks, targeting, schedule, app-style preview); 23/23 live incl. end-to-end targeting.
- 2026-11-15 — Step 3.10 done: Versions & maintenance + generic SettingsCard; security-settings permission fix (migration 020); 15/15 live checks. Recorded D17 (keep current app UI; panel → connect → optional account).
- 2026-11-15 — Steps 3.3 + 3.4 done: Login & panels page (sign-in policy, Choose-your-panel editor + preview, DB guard); 10/10 live checks.
- 2026-11-15 — Step 3.1 done: Branding & theme editor with live phone/TV preview; 10/10 live checks.
- 2026-11-15 — Steps 3.0 + 3.2 done: publish bar + image storage + feature flags page; 16/16 live checks.
- 2026-11-15 — Speed fix (live site slow): measured 1.6–2.8 s per signed-in page on Vercel. Causes: Supabase in Tokyo (ap-northeast-1) while Vercel functions run in the US by default, and 5–6 sequential Supabase round trips per page. Fixes: `apps/admin/vercel.json` regions `hnd1` (Tokyo, same as Supabase); `getClaims()` (local ES256 JWT verification, no Auth round trip) in proxy + `getAdminGate`; migration 016 `admin_session()` = 2FA state + permissions in ONE call (was 2). Now ~2 round trips per page. Verified: tsc/eslint clean, MFA live check 12/12, page renders for 3 roles. **Deployed by you (pushed to main); live re-measure with a temporary 2FA admin: 0.60–0.77 s total, TTFB ≈0.25 s (was 1.6–2.8 s).** Render check now enrolls TOTP (you enabled `admin.require_two_factor`). Further option if ever needed: Supabase project in Mumbai (ap-south-1) + functions in bom1 (requires a new project + migration).
- 2026-11-15 — Step 2.5 done: My account (password) + admin 2FA enforced in the DB; 10/10 live MFA checks. Phase 2 complete.
- 2026-11-15 — Step 2.4 done: admins & roles page + safety rules in DB; 13/13 live checks, 3-role render check.
- 2026-11-15 — Step 2.3 done: audit log page + reusable DataTable/toolbar; permission + no-leak checks pass.
- 2026-11-15 — Black & red default theme (Flutter defaults, published config v9, admin CSS, regenerated red icons). Step 2.2 done: admin layout + dashboard in the reference style; signed-in render verified with a temporary admin.
- 2026-11-15 — Step 2.1 done: admin sign-in + guards; 20/20 live signed-in RLS checks pass.
- 2026-11-15 — Step 1.8 done: Dart contract models + 12 tests (real config fixture). Phase 1 complete.
- 2026-11-15 — Step 1.7 revised: Top 10/rails from the panel, TMDB on demand only (migrations 007–009, function redeployed, config v6).
- 2026-11-15 — Step 1.7 done: metadata-tmdb deployed; resolve/season/lists verified live; catalog seeded (51 movies, 58 series), Top 10 live.
- 2026-11-15 — Step 1.6 done: sports schema + get_matches/get_match live; visibility rules verified.
- 2026-11-15 — Step 1.5 done: global catalog + trigram search live; read/deny + typo search verified.
- 2026-11-15 — Step 1.4 done: home builder tables in the published config (v2); anon checks pass.
- 2026-11-15 — Step 1.3 done: app config tables + publish/snapshot + `get_app_config` live; anon checks pass.
- 2026-11-14 — Step 1.2 done: identity/RBAC/audit migration live on Supabase; anon access denied everywhere (live check); TS types generated and wired into clients.
