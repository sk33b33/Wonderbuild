#!/usr/bin/env bash
# Builds the WonderBuild vertical slice for Windows, Android and Linux into build/ (WB-021).
# Needs Godot 4.5.1 with its export templates installed (see docs/BUILDING.md).
#
#   GODOT=/path/to/Godot_v4.5.1-stable ./tools/export.sh            # debug builds (Android signed with the debug key)
#   GODOT=/path/to/Godot_v4.5.1-stable ./tools/export.sh release    # release builds
#
# Android signing comes from Godot's environment variables, never from files in the repository:
#   debug:   GODOT_ANDROID_KEYSTORE_DEBUG_PATH / _USER / _PASSWORD (or the editor's debug keystore)
#   release: GODOT_ANDROID_KEYSTORE_RELEASE_PATH / _USER / _PASSWORD
set -euo pipefail

GODOT="${GODOT:-godot}"
MODE="${1:-debug}"
cd "$(dirname "$0")/.."

if [[ "$MODE" != "debug" && "$MODE" != "release" ]]; then
  echo "usage: tools/export.sh [debug|release]" >&2
  exit 2
fi
if [[ "$MODE" == "release" && -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ]]; then
  echo "Release Android builds need GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD." >&2
  exit 2
fi

version="$("$GODOT" --version | head -n1)"
if [[ "$version" != 4.5.1.stable* ]]; then
  echo "Expected Godot 4.5.1 stable, found: $version" >&2
  exit 2
fi

echo "== Checking the project first"
"$GODOT" --headless --path . --editor --quit
"$GODOT" --headless --path . -s res://tests/run_tests.gd

mkdir -p build/windows build/android build/linux
declare -A OUT=(
  ["Windows Desktop"]="build/windows/WonderBuild.exe"
  ["Android"]="build/android/WonderBuild.apk"
  ["Linux"]="build/linux/WonderBuild.x86_64"
)
failed=0
for preset in "Windows Desktop" "Android" "Linux"; do
  echo "== Exporting $preset ($MODE)"
  if ! "$GODOT" --headless --path . "--export-$MODE" "$preset" "${OUT[$preset]}"; then
    echo "!! $preset export failed" >&2
    failed=1
  fi
done

echo "== Smoke test of the Linux build"
if [[ -x build/linux/WonderBuild.x86_64 ]]; then
  build/linux/WonderBuild.x86_64 --headless --quit-after 120
fi

ls -la build/*/
exit $failed
