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
