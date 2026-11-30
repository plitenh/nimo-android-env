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
    in
    {
      formatter.${system} = pkgs.nixfmt;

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

        shellHook = ''
          export JAVA_HOME="${pkgs.jdk17.home}"
          export ANDROID_HOME="${androidSdk}/libexec/android-sdk"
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
