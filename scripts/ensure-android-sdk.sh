#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_sdk="${ANDROID_HOME:-}"
sdk_root="${ANDROID_SDK_ROOT:-$repo_root/.android-sdk}"

if [ -z "$source_sdk" ]; then
  echo "ANDROID_HOME is not set; run 'nix develop' first." >&2
  exit 1
fi

mkdir -p "$sdk_root"

if [ ! -d "$sdk_root/platforms" ] || [ ! -d "$sdk_root/build-tools" ]; then
  cp -a "$source_sdk/." "$sdk_root/"
fi

chmod -R u+w "$sdk_root"
export ANDROID_HOME="$sdk_root"
export ANDROID_SDK_ROOT="$sdk_root"

yes | sdkmanager --sdk_root="$sdk_root" \
  "platform-tools" \
  "platforms;android-36" \
  "build-tools;36.0.0" \
  "build-tools;35.0.0" \
  "platforms;android-33" \
  "ndk;27.1.12297006" \
  "cmake;4.1.2" \
  "emulator" \
  "system-images;android-36;google_apis;x86_64" >/dev/null

printf '%s\n' "$sdk_root"
