#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sdk_root="$(bash "$repo_root/scripts/ensure-android-sdk.sh")"
avd_name="${AVD_NAME:-$(cat "$repo_root/.avd-name" 2>/dev/null || echo nimo_api36)}"

export ANDROID_HOME="$sdk_root"
export ANDROID_SDK_ROOT="$sdk_root"

if adb devices | awk 'NR > 1 && $2 == "device" { found=1 } END { exit !found }'; then
  echo "Emulator already connected"
  exit 0
fi

emulator -avd "$avd_name" \
  -no-snapshot \
  -no-audio \
  -no-boot-anim \
  -gpu swiftshader_indirect \
  >/tmp/nimo-emulator.log 2>&1 &

echo $! > "$repo_root/.emulator-pid"

adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do
  sleep 2
done

echo "Emulator ready: $avd_name"
