# Building and running the vertical slice (WB-021)

## Run from the editor
1. Install **Godot 4.5.1 stable** (standard build, not .NET) from godotengine.org.
2. Open this folder in Godot (Import → `project.godot`). The first import takes a minute.
3. Press F5. The main scene is `scenes/main/main.tscn`.

## Check the project (same checks the export script runs)
```
godot --headless --path . --editor --quit                 # project opens with no errors
godot --headless --path . -s res://tests/run_tests.gd     # automated tests, exit code 0 = all passed
godot --headless --path . --quit-after 120                # game starts and runs 120 frames
godot --headless --path . -s res://tests/soak.gd -- 5 2000   # optional: long random play sessions
godot --headless --path . -s res://tests/profile.gd       # optional: performance profile (docs/PERFORMANCE.md)
```

## One-time setup for exporting
1. **Export templates:** in Godot, Editor → Manage Export Templates → Download and Install (4.5.1). Or download
   `Godot_v4.5.1-stable_export_templates.tpz` from the official release page, check it against the release's
   `SHA512-SUMS.txt`, and install it from the same dialog.
2. **Android only:**
   - JDK 17 or newer.
   - Android SDK with `platform-tools`, `build-tools` (35.x) and `platforms;android-35`. Android Studio installs
     these, or the command-line tools: `sdkmanager "platform-tools" "build-tools;35.0.1" "platforms;android-35"`.
   - In Godot: Editor Settings → Export → Android → set *Android SDK Path* and *Java SDK Path*.
   - A debug keystore: Godot makes one for you, or set `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `_USER`, `_PASSWORD`.
   - For a release build, make your own keystore (`keytool -genkeypair ...`) and keep it **out of the repository**.
     Pass it with `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` and
     `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`. Losing it means you can't update the app on Google Play.
   - Change `package/unique_name` (`com.wonderbuild.slice`) in the Android preset to your own before publishing.

## Export
```
GODOT=/path/to/godot ./tools/export.sh           # debug builds
GODOT=/path/to/godot ./tools/export.sh release   # release builds (needs the release keystore variables)
```
The script checks the Godot version, runs the editor check and the tests, exports the three presets in
`export_presets.cfg`, and smoke-tests the Linux build. Output goes to `build/` (ignored by git):

| Preset | File | Notes |
|---|---|---|
| Windows Desktop | `build/windows/WonderBuild.exe` | x86_64, game data embedded in the .exe. Debug builds also make `WonderBuild.console.exe` (shows the log). |
| Android | `build/android/WonderBuild.apk` | arm64-v8a only (covers current phones), target SDK 35, landscape, immersive. |
| Linux | `build/linux/WonderBuild.x86_64` | Used for the automated smoke test; also playable on Linux. |

You can also export from the editor: Project → Export, pick a preset, Export Project.

## Install and play
- **Windows:** copy `WonderBuild.exe` anywhere and run it. Windows SmartScreen may warn because the file isn't
  code-signed: More info → Run anyway.
- **Android:** turn on Developer options and USB debugging on the phone, then `adb install -r build/android/WonderBuild.apk`.
  Or copy the APK to the phone and open it (allow installing from that app). Uninstall an older copy first if it
  was signed with a different key.

## Where the game keeps its files
Saves (`saves/`) and settings (`settings.cfg`) live in Godot's user folder:
- Windows: `%APPDATA%\Godot\app_userdata\WonderBuild\`
- Android: the app's private storage (cleared by App info → Storage → Clear storage)
- Linux: `~/.local/share/godot/app_userdata/WonderBuild/`

## What was verified (2026-12-06, in a Linux cloud container)
- The script ran end to end with Godot 4.5.1 and the official templates (checksum verified): tests passed and all
  three builds were made.
- The Linux build started headless and ran with no errors.
- The APK passes `apksigner verify` (debug key) and `aapt2` reports package `com.wonderbuild.slice` 0.1.0,
  arm64-v8a, target SDK 35.
- **Not verified:** running the Windows .exe or installing the APK on a phone (no Windows machine or phone in the
  container). Do that first: `docs/MANUAL_QA.md`, `docs/PERFORMANCE.md` "Device checks".

## Screenshots for look changes
`tools/screenshots.gd` takes the same five views every time (near, build, test, island, menu), so look changes
can be compared before and after. It needs a display; on a server use `xvfb-run`:
```
xvfb-run godot --path . --resolution 1280x720 -s res://tools/screenshots.gd                      # Mobile renderer
xvfb-run godot --path . --rendering-method gl_compatibility --resolution 1280x720 -s res://tools/screenshots.gd
```
Pictures go to `SHOTDIR` (default `user://screenshots`). Without a GPU, the Mobile renderer can run on Mesa's
software Vulkan driver (`mesa-vulkan-drivers`, `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json`), but that
driver breaks lighting when sun shadows are on: set `NOSHADOW=1` there and check shadows with the Compatibility
renderer or on a device.
