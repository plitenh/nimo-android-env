{
  description = "NIMO Android emulator and Expo development environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          android_sdk.accept_license = true;
        };
      };

      androidComposition = pkgs.androidenv.composeAndroidPackages {
        includeNDK = true;
        includeEmulator = true;
        includeSystemImages = true;
        platformVersions = [ "36" ];
        abiVersions = [ "x86_64" ];
        systemImageTypes = [ "google_apis" ];
      };

      androidSdk = androidComposition.androidsdk;
      platformTools = androidComposition.platform-tools;
      emulator = androidComposition.emulator;
      systemImages = androidComposition.system-images;
      androidHome = "${androidSdk}/libexec/android-sdk";
      nimoPatch = ./patches/nimo-simulated-glasses.patch;

      graphicsLibs = [
        pkgs.libGL
        pkgs.libx11
        pkgs.libxext
        pkgs.libxrender
        pkgs.libxrandr
        pkgs.libxfixes
        pkgs.libxcursor
        pkgs.libpulseaudio
        pkgs.dbus
        pkgs.nss
        pkgs.nspr
        pkgs.alsa-lib
        pkgs.cairo
        pkgs.pango
        pkgs.gdk-pixbuf
        pkgs.gtk3
        pkgs.udev
        pkgs.kmod
      ];

      ensureSdk = pkgs.writeShellApplication {
        name = "nimo-ensure-sdk";
        runtimeInputs = [
          androidSdk
          platformTools
          pkgs.jdk17
          pkgs.which
          pkgs.coreutils
        ];
        text = ''
          set -euo pipefail

          export JAVA_HOME="${pkgs.jdk17.home}"
          export ANDROID_HOME="${androidHome}"
          export ANDROID_SDK_ROOT="''${ANDROID_SDK_ROOT:-$PWD/.android-sdk}"

          mkdir -p "$ANDROID_SDK_ROOT"

          if [ ! -d "$ANDROID_SDK_ROOT/platforms" ] || [ ! -d "$ANDROID_SDK_ROOT/build-tools" ]; then
            cp -a "${androidHome}/." "$ANDROID_SDK_ROOT/"
          fi

          chmod -R u+w "$ANDROID_SDK_ROOT"

          set +o pipefail
          yes | sdkmanager --sdk_root="$ANDROID_SDK_ROOT" \
            "platform-tools" \
            "platforms;android-36" \
            "build-tools;36.0.0" \
            "build-tools;35.0.0" \
            "platforms;android-33" \
            "ndk;27.1.12297006" \
            "cmake;4.1.2" \
            "emulator" \
            "system-images;android-36;google_apis;x86_64" >/dev/null
          sdk_status=$?
          set -o pipefail
          if [ "$sdk_status" -ne 0 ]; then
            exit "$sdk_status"
          fi

          printf '%s\n' "$ANDROID_SDK_ROOT"
        '';
      };

      ensureMentraos = pkgs.writeShellApplication {
        name = "nimo-ensure-mentraos";
        runtimeInputs = [
          pkgs.git
          pkgs.coreutils
          pkgs.which
        ];
        text = ''
          set -euo pipefail

          repo_dir="''${MENTRAOS_DIR:-$PWD/MentraOS}"
          branch="''${MENTRAOS_BRANCH:-scriptable-simulated-glasses}"
          remote="''${MENTRAOS_REMOTE:-https://github.com/plitenh/MentraOS.git}"
          patch_file="${nimoPatch}"

          if ! git -C "$repo_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            git clone --depth=2 --branch "$branch" "$remote" "$repo_dir"
          fi

          git -C "$repo_dir" fetch --depth=2 "$remote" "$branch" >&2
          git -C "$repo_dir" checkout --detach "FETCH_HEAD~1" >&2

          if git -C "$repo_dir" apply --reverse --check "$patch_file" >/dev/null 2>&1; then
            echo "NIMO patch already applied" >&2
          else
            git -C "$repo_dir" apply "$patch_file"
            echo "Applied NIMO patch: $patch_file" >&2
          fi

          printf '%s\n' "$repo_dir"
        '';
      };

      buildTestNimo = pkgs.writeShellApplication {
        name = "nimo-build-test-nimo";
        runtimeInputs = [
          ensureMentraos
          ensureSdk
          pkgs.jdk17
          pkgs.gradle
          pkgs.git
          pkgs.which
          pkgs.coreutils
          pkgs.gnumake
          pkgs.gcc
          pkgs.pkg-config
          pkgs.binutils
          pkgs.gnutar
          pkgs.unzip
          pkgs.python3
        ];
        text = ''
          set -euo pipefail

          export JAVA_HOME="${pkgs.jdk17.home}"

          repo_dir="$(nimo-ensure-mentraos)"
          sdk_root="$(nimo-ensure-sdk)"

          export ANDROID_HOME="$sdk_root"
          export ANDROID_SDK_ROOT="$sdk_root"

          cd "$repo_dir/mobile/modules/bluetooth-sdk/android"
          gradle --no-daemon testDebugUnitTest \
            --tests "com.mentra.bluetoothsdk.sgcs.SimulatedGlassesScriptingTest"

          cd "$repo_dir/examples/bluetooth/android"
          ./gradlew :app:assembleDebug -PexampleAbi=x86_64

          echo "NIMO APK: $repo_dir/examples/bluetooth/android/app/build/outputs/apk/debug/app-debug.apk"
        '';
      };

      createAvd = pkgs.writeShellApplication {
        name = "nimo-create-avd";
        runtimeInputs = [
          ensureSdk
          androidSdk
          platformTools
          pkgs.jdk17
          pkgs.coreutils
        ];
        text = ''
          set -euo pipefail

          export JAVA_HOME="${pkgs.jdk17.home}"
          sdk_root="$(nimo-ensure-sdk)"
          avd_name="''${AVD_NAME:-nimo_api36}"

          export ANDROID_HOME="$sdk_root"
          export ANDROID_SDK_ROOT="$sdk_root"
          export ANDROID_AVD_HOME="$PWD/.android/avd"
          mkdir -p "$ANDROID_AVD_HOME"

          avdmanager create avd \
            --name "$avd_name" \
            --package "system-images;android-36;google_apis;x86_64" \
            --device "pixel_7" \
            --force

          printf '%s\n' "$avd_name" > "$PWD/.avd-name"
          echo "AVD created: $avd_name"
        '';
      };

      startEmulator = pkgs.writeShellApplication {
        name = "nimo-start-emulator";
        runtimeInputs = [
          ensureSdk
          androidSdk
          platformTools
          emulator
          pkgs.jdk17
          pkgs.coreutils
          pkgs.gawk
        ]
        ++ graphicsLibs;
        text = ''
          set -euo pipefail

          export JAVA_HOME="${pkgs.jdk17.home}"
          export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath graphicsLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
          export QT_QPA_PLATFORM=offscreen

          sdk_root="$(nimo-ensure-sdk)"
          avd_name="''${AVD_NAME:-$(cat "$PWD/.avd-name" 2>/dev/null || echo nimo_api36)}"

          export ANDROID_HOME="$sdk_root"
          export ANDROID_SDK_ROOT="$sdk_root"
          export ANDROID_AVD_HOME="$PWD/.android/avd"

          if adb devices | awk '$1 ~ /^emulator-/ && $2 == "device" { found = 1 } END { exit !found }'; then
            echo "Emulator already connected"
            exit 0
          fi

          accel_args=()
          if [ ! -e /dev/kvm ] || [ ! -r /dev/kvm ] || [ ! -w /dev/kvm ]; then
            accel_args+=("-accel" "off")
            export ANDROID_I_WANT_MY_TCG=yes
          fi

          emulator -avd "$avd_name" \
            -no-snapshot \
            -no-window \
            -no-audio \
            -no-boot-anim \
            -no-metrics \
            -crash-report-mode disabled \
            -gpu swiftshader_indirect \
            "''${accel_args[@]}" \
            >/tmp/nimo-emulator.log 2>&1 &

          echo $! > "$PWD/.emulator-pid"

          emulator_pid=$!
          echo "$emulator_pid" > "$PWD/.emulator-pid"

          serial=""
          for _ in $(seq 1 120); do
            serial="$(adb devices | awk '$1 ~ /^emulator-/ { print $1; exit }')"
            if [ -n "$serial" ]; then
              break
            fi
            if ! kill -0 "$emulator_pid" 2>/dev/null; then
              echo "Emulator process exited" >&2
              exit 1
            fi
            sleep 2
          done

          if [ -z "$serial" ]; then
            echo "Emulator did not appear in adb" >&2
            exit 1
          fi

          adb -s "$serial" wait-for-device
          until [ "$(adb -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do
            if ! kill -0 "$emulator_pid" 2>/dev/null; then
              echo "Emulator process exited before boot completed" >&2
              exit 1
            fi
            sleep 2
          done

          echo "Emulator ready: $avd_name"
        '';
      };

      runNimoApp = pkgs.writeShellApplication {
        name = "nimo-run-nimo-app";
        runtimeInputs = [
          ensureSdk
          androidSdk
          platformTools
          pkgs.jdk17
          pkgs.bun
          pkgs.nodejs_22
          pkgs.git
          pkgs.which
          pkgs.coreutils
        ]
        ++ graphicsLibs;
        text = ''
          set -euo pipefail

          export JAVA_HOME="${pkgs.jdk17.home}"
          export LD_LIBRARY_PATH="${pkgs.lib.makeLibraryPath graphicsLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

          sdk_root="$(nimo-ensure-sdk)"
          mobile_dir="''${MENTRAOS_MOBILE:-$HOME/w/MentraOS/mobile}"

          export ANDROID_HOME="$sdk_root"
          export ANDROID_SDK_ROOT="$sdk_root"
          export ANDROID_AVD_HOME="$PWD/.android/avd"

          if [ ! -d "$mobile_dir" ]; then
            echo "NIMO app directory not found: $mobile_dir" >&2
            echo "Set MENTRAOS_MOBILE to the mobile app directory." >&2
            exit 1
          fi

          if [ -z "''${MAPBOX_DOWNLOADS_TOKEN:-}" ]; then
            echo "MAPBOX_DOWNLOADS_TOKEN is not set; Mapbox dependencies may fail to download." >&2
          fi

          cd "$mobile_dir"
          bun install
          bun android
        '';
      };

      check = pkgs.writeShellApplication {
        name = "nimo-check";
        runtimeInputs = [
          pkgs.nix
          pkgs.git
        ];
        text = ''
          set -euo pipefail
          exec nix flake check --no-build "$PWD"
        '';
      };

      mkApp = name: drv: {
        type = "app";
        program = "${drv}/bin/${name}";
        meta.description = name;
      };
    in
    {
      formatter.${system} = pkgs.nixfmt;

      apps.${system} = {
        default = mkApp "nimo-check" check;
        ensure-sdk = mkApp "nimo-ensure-sdk" ensureSdk;
        create-avd = mkApp "nimo-create-avd" createAvd;
        start-emulator = mkApp "nimo-start-emulator" startEmulator;
        run-nimo-app = mkApp "nimo-run-nimo-app" runNimoApp;
        ensure-mentraos = mkApp "nimo-ensure-mentraos" ensureMentraos;
        build-test-nimo = mkApp "nimo-build-test-nimo" buildTestNimo;
        check = mkApp "nimo-check" check;
      };

      devShells.${system}.default = pkgs.mkShell {
        name = "nimo-android-env";

        buildInputs = [
          androidSdk
          platformTools
          emulator
        ]
        ++ systemImages
        ++ [
          pkgs.jdk17
          pkgs.nodejs_22
          pkgs.bun
          pkgs.gradle
          pkgs.git
          pkgs.which
          pkgs.curl
          pkgs.jq
          pkgs.gnumake
          pkgs.gcc
          pkgs.binutils
          pkgs.pkg-config
          pkgs.python3
        ]
        ++ graphicsLibs;

        shellHook = ''
          export JAVA_HOME="${pkgs.jdk17.home}"
          export ANDROID_HOME="${androidHome}"
          export ANDROID_SDK_ROOT="$ANDROID_HOME"
          export ANDROID_AVD_HOME="$PWD/.android/avd"
          export PATH="${androidSdk}/bin:${platformTools}/bin:${emulator}/bin:$PATH"

          echo "NIMO Android environment ready"
          echo "ANDROID_HOME=$ANDROID_HOME"
          echo "JAVA_HOME=$JAVA_HOME"
        '';
      };
    };
}
