# NIMO Android environment

A Nix-based Android development environment for debugging and CI of the NIMO
app. It provides JDK 17, Android SDK 36, the x86_64 Google APIs system image,
the Android emulator, Node.js 22, Bun, and the common graphics/audio runtime
libraries.

## Quick start

```bash
cd ~/w/nimo-android-env
nix run .#create-avd
nix run .#start-emulator
nix run .#run-nimo-app
```

If the NIMO app is not at `~/w/MentraOS/mobile`, set `MENTRAOS_MOBILE`:

```bash
MENTRAOS_MOBILE=/path/to/MentraOS/mobile nix run .#run-nimo-app
```

## Nix commands

| Command | Description |
|---------|-------------|
| `nix run` or `nix run .#check` | Evaluate the flake without building |
| `nix run .#ensure-sdk` | Prepare the writable Android SDK in `.android-sdk/` |
| `nix run .#create-avd` | Create the default AVD: `nimo_api36` |
| `nix run .#start-emulator` | Start the AVD and wait for `sys.boot_completed` |
| `nix run .#run-nimo-app` | Run `bun install` and `bun android` in `MENTRAOS_MOBILE` |
| `nix run .#ensure-mentraos` | Fetch MentraOS, check out the patch base, and apply `patches/nimo-simulated-glasses.patch` |
| `nix run .#build-test-nimo` | Run the NIMO SDK unit test and build the x86_64 example APK |

`nix develop` is still available for interactive Android, Gradle, or Node
tooling.

## Environment variables

| Variable | Default | Description |
|----------|---------|-------------|
| `AVD_NAME` | `nimo_api36` | AVD name |
| `MENTRAOS_MOBILE` | `~/w/MentraOS/mobile` | NIMO app directory |
| `MENTRAOS_DIR` | `./MentraOS` | MentraOS checkout used by `ensure-mentraos` and `build-test-nimo` |
| `MENTRAOS_BRANCH` | `scriptable-simulated-glasses` | Fork branch containing the NIMO patch |
| `MENTRAOS_REMOTE` | `https://github.com/plitenh/MentraOS.git` | MentraOS remote used when cloning |
| `MAPBOX_DOWNLOADS_TOKEN` | empty | Required when Mapbox dependencies need authentication |
| `GSTREAMER_ROOT_ANDROID` | `examples/bluetooth/android/.gstreamer/Android.sdk` | Reuse an existing GStreamer Android SDK instead of downloading it |
| `ANDROID_SDK_ROOT` | `.android-sdk` | Writable SDK root directory |

## Notes

- The Nix Android SDK is read-only by default, so `nimo-ensure-sdk` copies it
  to the repository-local `.android-sdk/` directory.
- The first run downloads NDK 27.1.12297006 and the Android 36 system image,
  which can take a while.
- The Android emulator uses `/dev/kvm` when available. Without KVM it falls
  back to software mode and runs more slowly.
