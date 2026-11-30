#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sdk_root="$(bash "$repo_root/scripts/ensure-android-sdk.sh")"
mobile_dir="${MENTRAOS_MOBILE:-$HOME/w/MentraOS/mobile}"

export ANDROID_HOME="$sdk_root"
export ANDROID_SDK_ROOT="$sdk_root"

if [ ! -d "$mobile_dir" ]; then
  echo "NIMO app directory not found: $mobile_dir" >&2
  echo "Set MENTRAOS_MOBILE to the mobile app directory." >&2
  exit 1
fi

if [ -z "${MAPBOX_DOWNLOADS_TOKEN:-}" ]; then
  echo "MAPBOX_DOWNLOADS_TOKEN is not set; Mapbox dependencies may fail to download." >&2
fi

cd "$mobile_dir"
bun install
bun android
