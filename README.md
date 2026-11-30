# NIMO Android environment

A Nix-based Android development environment for debugging and CI of the NIMO
app. It provides JDK 17, Android SDK 36, the x86_64 Google APIs system image,
the Android emulator, Node.js 22, Bun, and the common graphics/audio runtime
libraries.

## Quick start

```bash
cd ~/w/nimo-android-env
nix develop
```

Once inside the shell, prepare the writable SDK and AVD:

```bash
scripts/create-avd.sh
```

Then run the NIMO app:

```bash
MENTRAOS_MOBILE=/path/to/MentraOS/mobile scripts/run-nimo-app.sh
```

If the repository is located at `~/w/MentraOS/mobile`, you can run it directly:

```bash
scripts/run-nimo-app.sh
```

## Scripts

- `scripts/ensure-android-sdk.sh`
  - Copies the read-only Nix SDK to `.android-sdk/`
  - Installs the platform, build-tools, NDK, CMake, emulator, and system image
    required by the project
  - Prints the writable `ANDROID_SDK_ROOT`

- `scripts/create-avd.sh`
  - Creates the default AVD: `nimo_api36`
  - The name can be overridden with `AVD_NAME`

- `scripts/start-emulator.sh`
  - Starts the existing AVD and waits for `sys.boot_completed`
  - Uses software rendering when KVM is unavailable
  - Writes logs to `/tmp/nimo-emulator.log`

- `scripts/run-nimo-app.sh`
  - Enters `MENTRAOS_MOBILE`
  - Runs `bun install` and `bun android`
  - Allows extra environment variables required by Android/Gradle builds

## Environment variables

| Variable | Default | Description |
|----------|---------|-------------|
| `AVD_NAME` | `nimo_api36` | AVD name |
| `MENTRAOS_MOBILE` | `~/w/MentraOS/mobile` | NIMO app directory |
| `MAPBOX_DOWNLOADS_TOKEN` | empty | Required when Mapbox dependencies need authentication |
| `ANDROID_SDK_ROOT` | `.android-sdk` | Writable SDK root directory |

## Notes

- The Nix Android SDK is read-only by default, so the scripts copy it to the
  repository-local `.android-sdk/` directory.
- The first run downloads NDK 27.1.12297006 and the Android 36 system image,
  which can take a while.
- The Android emulator uses `/dev/kvm` when available. Without KVM it falls
  back to software mode and runs more slowly.
