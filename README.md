# Midnight Wallpaper

A small Flutter app that changes the Android home and lock screen wallpaper
once a day, at 00:00 device time, cycling through the images bundled in
`assets/wallpapers/`.

## What's in the box

```
lib/
  main.dart                     app entry + dark Material 3 theme
  src/
    wallpaper_catalog.dart      reads assets/wallpapers/ from the asset manifest
    wallpaper_platform.dart     MethodChannel wrapper over the native layer
    wallpaper_controller.dart   app state (active image, schedule, permission)
    home_page.dart              preview, rotation switch, image grid
    formatting.dart             date / countdown helpers
  android/app/src/main/kotlin/com/example/wallpaper_app/
    MainActivity.kt             FlutterActivity + MethodChannel handlers
    WallpaperState.kt           SharedPreferences-backed state
    WallpaperApplier.kt         setStream / setBitmap from a bundled asset (turns it 90° in landscape)
    Rotation.kt                 "apply index" / "advance to next"
    AlarmScheduler.kt           arms the next midnight alarm
    MidnightReceiver.kt         runs at 00:00: swaps the image, re-arms
    BootReceiver.kt             re-arms after reboot / update / clock change
    WallpaperBridge.kt          pushes state changes to a running Flutter UI
assets/wallpapers/              the image folder (30 images: 5 generated + 25 imported)
tool/generate_wallpapers.py     regenerates the 30 placeholder images
test/widget_test.dart           unit + widget tests
```

## Adding or changing wallpapers

Drop `.jpg`, `.jpeg`, `.png` or `.webp` files into `assets/wallpapers/` and
rebuild. Nothing else to edit: the folder is read at runtime from the asset
manifest, and the resulting ordered list is handed to the native scheduler, so
the app and the midnight job always agree on the order (alphabetical, which is
why the samples are prefixed `01-`, `02-`, ...).

Tap any thumbnail to apply it immediately; otherwise the sequence simply
advances one image per night and wraps around at the end.

The gallery pages through the folder: **six at a time** on a phone (3 columns ×
2 rows) and **eight to ten at a time** on a wide layout, swiping sideways for
the next page. Page size is derived from `columns * rows` in
`_WallpaperPager`, so a count that is not a multiple of the page size leaves
gaps on the last page.

### Layouts

`HomePage` switches at `wideBreakpoint` (700 logical px):

|                 | Compact (< 700)      | Wide (≥ 700)                                                                 |
| --------------- | -------------------- | ---------------------------------------------------------------------------- |
| Structure       | one scrolling column | controls pane (≈360 px) beside the gallery                                   |
| Preview height  | fixed 360            | 36 % of the window height, clamped 150–320                                   |
| Gallery         | 3 × 2 = 6 per page   | 3–6 columns × 2 rows, sized so the pane needs no scrolling                   |
| Preview         | cropped hero         | the picture, cropped to fill the card; turned 90° on wide windows       |
| Intro paragraph | always               | hidden in short panes (< 500 px, e.g. landscape phones)                      |
| Refresh         | pull to refresh      | refresh button in the header                                                 |

The breakpoint is width-based, so tablets in both orientations and landscape
phones get the two-pane layout while portrait phones keep the original one.

Wide (e.g. 1080x2340) images look best — Android crops to fit the screen.

## How the midnight change works

- The switch in the UI stores `rotationEnabled` and arms a single
  `AlarmManager.setExactAndAllowWhileIdle` alarm for the next local midnight.
- `MidnightReceiver` applies the next image with `WallpaperManager`, then arms
  the following midnight, so exactly one alarm is ever pending. On a display
  that is wider than it is tall (tablets, landscape phones) the applier decodes
  the portrait asset, turns the bitmap 90° clockwise and hands over that, so
  the launcher crops a horizontal section instead of a thin vertical sliver.
  In portrait the compressed asset is streamed through untouched. The preview
  card in the UI is turned the same way on landscape windows, so it always
  matches the home screen.
- The **Apply to** control (`lockScreenEnabled`, on by default) chooses the
  target: `Home + Lock` uses `FLAG_SYSTEM or FLAG_LOCK`, while `Home only` uses
  `FLAG_SYSTEM` and leaves an existing lock screen wallpaper untouched.
  Changing it re-applies the current image immediately. If a device rejects the
  lock screen flag, the applier retries with the home screen only.
- `BootReceiver` re-arms after a reboot, app update, time change or timezone
  change (alarms do not survive those).
- The native side owns the state because the alarm can fire when the Flutter
  engine is not running. The UI reads it back through the channel and receives
  `onWallpaperChanged` events while it is in the foreground.

### Permissions

| Permission               | Why                                  |
| ------------------------ | ------------------------------------ |
| `SET_WALLPAPER`          | normal permission, no runtime prompt |
| `RECEIVE_BOOT_COMPLETED` | re-arm the alarm after a reboot      |
| `SCHEDULE_EXACT_ALARM`   | exact 00:00 change on Android 12+    |

On Android 12+ exact alarms need a one-time user grant ("Alarms &
reminders"). The app shows a banner with an **Allow** button until it is
granted. Without it, the code falls back to `setAndAllowWhileIdle`, which
Android may run up to an hour late. Some OEM battery managers also delay
background alarms; the app does not request an exemption from battery
optimisation.

## Signing

Release APKs must be signed with the same key every time, otherwise Android
refuses to install a new build over an existing one
(`INSTALL_FAILED_UPDATE_INCOMPATIBLE` / "App not installed"). Updating an APK is
only allowed when the new file carries the same certificate as the installed
one.

Out of the box the release build falls back to `~/.android/debug.keystore`.
That file is generated per machine, and a GitHub-hosted runner starts empty, so
every CI run produced a _different_ certificate — that is why updates were
rejected.

### One-time setup

```bash
# 1. Create a keystore (keep it, and its passwords, somewhere safe).
#    keytool warns that JKS is a proprietary format - harmless, Android signs
#    with JKS or PKCS12 equally well.
keytool -genkeypair -v -keystore android/release.jks -storetype JKS \
  -keyalg RSA -keysize 2048 -validity 10000 -alias wallpaper

# 2. Base64 it for GitHub.
#    Linux / headless (no clipboard): write a file, open it, copy its contents.
base64 -w0 android/release.jks > android/release.jks.b64
#    macOS:
base64 -i android/release.jks | pbcopy
#    With the GitHub CLI, no copying needed:
gh secret set ANDROID_KEYSTORE_BASE64 < android/release.jks.b64

# 3. Add these repository secrets
#    ANDROID_KEYSTORE_BASE64    the base64 string from step 2
#    ANDROID_KEYSTORE_PASSWORD  the store password
#    ANDROID_KEY_ALIAS          e.g. wallpaper
#    ANDROID_KEY_PASSWORD       the key password
```

`android/release.jks`, `key.properties` and `*.jks.b64` are all gitignored —
never commit them.

The workflow writes `android/release.jks` and `android/key.properties` from
those secrets before building; both are gitignored. Without the secret the
build still succeeds but prints a warning and produces a debug-signed APK that
cannot update an install. To sign locally, create the same two files yourself:

```properties
# android/key.properties
storeFile=release.jks
storePassword=...
keyAlias=wallpaper
keyPassword=...
```

CI also passes `--build-number=${{ github.run_number }}`, so each build gets a
higher `versionCode` and sideloaded updates never look like a downgrade.

> Installing the first APK built with the new key still needs one uninstall,
> because the currently installed copy was signed with a previous throwaway
> debug key. After that, updates install normally. If you lose the keystore you
> have to go through that once more — there is no way to migrate an app to a new
> signing key on-device.

## Development

```bash
flutter pub get
flutter analyze        # currently: no issues
flutter test           # 7 tests
flutter run            # needs a connected Android device/emulator
flutter build apk --debug
```

Regenerate the placeholder artwork:

```bash
python3 tool/generate_wallpapers.py
```

> This script **empties `assets/wallpapers/` first** and writes the original 30
> generated images back. It is a bootstrap tool — running it after importing
> your own artwork deletes that artwork.

### Toolchain on this machine

Installed for this workspace (not part of the repo):

| Tool                                          | Location                                                 |
| --------------------------------------------- | -------------------------------------------------------- |
| Flutter 3.50.2 (stable) + Dart 3.14.2         | `flutter` (snap), SDK in `~/snap/flutter/common/flutter` |
| JDK 17 (Temurin, arm64)                       | `~/dev-tools/jdk-17.0.21.1+2`                            |
| Android SDK (platform 36, build-tools 36.0.0) | `~/Android/Sdk`                                          |

`JAVA_HOME`, `ANDROID_HOME` and `PATH` are appended to `~/.bashrc`, so new
terminals pick them up automatically.

### Known limitation of this VM

This machine is **arm64**, and Google's `aapt2` (invoked by the Android Gradle
Plugin to compile resources) only ships as an x86-64 binary. On this box
`flutter build apk` therefore stops at `:app:processDebugResources` with
`AAPT2 ... Daemon startup failed`. This is a host-tool limitation, not an app
problem:

- `flutter analyze` — clean
- `flutter test` — 5/5 pass
- Kotlin sources compiled directly with `kotlinc` against `android.jar` +
  `flutter_embedding_debug.jar` — no errors
- `./gradlew :app:processDebugMainManifest` — manifest merges correctly
  (permissions, both receivers, label)

Build the APK on an x86-64 Linux machine, macOS or Windows, or on an Android
CI runner.
