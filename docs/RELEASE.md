# Release and version bump

## Version numbers

Phone: `apps/mobile/pubspec.yaml` → `version: x.y.z+build`  
TV: `apps/tv/pubspec.yaml` → same `x.y.z`, build number may differ.

From the repo root:

```bash
python3 tool/release/bump_version.py           # show current
python3 tool/release/bump_version.py --patch   # 6.0.36 → 6.0.37, build +1
python3 tool/release/bump_version.py --minor
python3 tool/release/bump_version.py --major
```

Then set Admin → Versions & maintenance (`latest` / `recommended` / `min`) and publish.

## Signing

Release builds use the debug key until you add:

`apps/mobile/android/key.properties`  
`apps/tv/android/key.properties`

```
storeFile=upload.jks
storePassword=…
keyAlias=…
keyPassword=…
```

`storeFile` is resolved from `apps/<app>/android/` (a relative name or an absolute path). Those files and `*.jks` are git-ignored. This step waits on your keystore. Do not paste passwords into chat or git.

## Build

```bash
# env/app.json must exist on the build machine
cd apps/mobile && flutter build apk --release
cd apps/tv && flutter build apk --release
```

Play upload wants an app bundle: `flutter build appbundle --release`.

## After the build

1. Install on a phone and, later, a low-end TV box
2. Connect each panel type, play live / movie / episode
3. Send Help & Support once
4. In admin, confirm the new version row if you changed update rules

Low-end TV performance measurement waits until TV work resumes.


## Google Play build (Onn Player, from 2026-12-31)

Package: `com.onnplayer.app` (`APP_ID` in `app.config`; permanent once on Play).

Upload key: `~/Keys/onnplayer/upload-keystore.jks` (alias `upload`), password in `~/Keys/onnplayer/README.txt`
and in the git-ignored `apps/mobile/android/key.properties`. Back the folder up; never commit it.
Upload certificate SHA-256: `BE:0E:A8:46:7C:ED:73:CC:0A:D4:20:E2:54:3E:E6:03:FC:C7:01:AC:21:14:F8:AE:5A:42:D4:7A:99:90:89:EC`.

```bash
cd apps/mobile
# Play bundle: no self-update path, no REQUEST_INSTALL_PACKAGES, no CAMERA
PLAY_STORE=true flutter build appbundle --release --dart-define=PLAY_STORE=true
# Sideload APK (website): self-update allowed
flutter build apk --release
```

Play Console declarations to expect: foreground services (media playback = background playback / PiP,
data sync = catalog download with a progress notification), cleartext HTTP (users' IPTV panels are often
http), no ads SDK, account deletion URL https://onnplayer.com/delete-account, privacy https://onnplayer.com/privacy.

### Upload from the command line (after the first manual upload)

Service account `play-publisher@onnplayer-192fa.iam.gserviceaccount.com` (key: `~/Keys/onnplayer/play-publisher.json`,
never in git). Play Console → Users and permissions → invite it with release permissions for Onn Player.

```bash
python3 tool/release/play_upload.py --check dist/onn-player-6.0.45-play.aab   # access check
python3 tool/release/play_upload.py dist/onn-player-6.0.46-play.aab --track internal --notes "What's new…"
```
