#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sdk_root="$(bash "$repo_root/scripts/ensure-android-sdk.sh")"
avd_name="${AVD_NAME:-nimo_api36}"

export ANDROID_HOME="$sdk_root"
export ANDROID_SDK_ROOT="$sdk_root"

avdmanager create avd \
  --name "$avd_name" \
  --package "system-images;android-36;google_apis;x86_64" \
  --device "pixel_7" \
  --force

printf '%s\n' "$avd_name" > "$repo_root/.avd-name"
echo "AVD created: $avd_name"
