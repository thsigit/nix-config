# common/rea-tools/android.nix
#
# Android-specific toolchain:
#
#  1. A declarative SDK derivation assembled from Google's own repository
#     artifacts. URLs, revisions and sha1 checksums are pinned from
#     https://dl.google.com/android/repository/repository2-3.xml (fetched
#     2026-12-21); the sha256 hashes below come from `nix-prefetch-url`.
#     Bumping a component = re-download, re-hash, update this file. There is
#     no nixpkgs package for the Android SDK; this derivation IS the source
#     of truth for it.
#
#  2. programs.nix-ld, because aapt2/zipalign/adb/emulator are generic-Linux
#     ELF binaries and NixOS has no global /lib64 loader. nix-ld's default
#     library set (glibc via the shim, stdenv.cc.cc for libgcc_s/libstdc++,
#     zlib, ...) already covers aapt2 and adb; libcxx is added here for
#     zipalign. See default.nix header for why not per-binary patchelf.
#
#  3. One build-time patchelf: zipalign's NEEDED entry "libc++.so" resolves
#     to a 28-byte linker SCRIPT inside nixpkgs' libcxx (the real ELF is
#     libc++.so.1.0), so the NEEDED entry is rewritten to libc++.so.1.
#
#  4. The TV/phone system images (~1.5 GB) are runtime state, not store
#     content: Google's sys-img XML is not stably fetchable, and images live
#     per-user anyway. `rea-sdk-init` seeds a writable SDK root that symlinks
#     the store components and prints the one-time install commands.
#
# Layout note: the derivation's $out mirrors a classic SDK root
# (cmdline-tools/latest, platform-tools, build-tools/35.0.0, platforms/,
# emulator/, licenses/), so relative SDK-root resolution inside Google's own
# scripts (sdkmanager, avdmanager, emulator) works unmodified.

{ config, lib, pkgs, ... }:

let
  cfg = config.services.rea-tools;
  enabled = cfg.enable && cfg.android.enable;

  # Pinned component sources (repository2-3.xml, 2026-12-21; sha256 via
  # nix-prefetch-url --type sha256).
  cmdlineToolsZip = pkgs.fetchurl {
    url = "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip";
    sha256 = "0n72wn95ry8nq6pv2r2j24yz9b8pg98avhvdbapm7dafgs2m0b9d"; # cmdline-tools;12.0
  };
  platformToolsZip = pkgs.fetchurl {
    url = "https://dl.google.com/android/repository/platform-tools_r37.0.3-linux.zip";
    sha256 = "1lahyi6dg7p8xpim6wl3pgjrvig49cfqlg8l10swmcmddha4hi91"; # platform-tools r37.0.3
  };
  buildToolsZip = pkgs.fetchurl {
    url = "https://dl.google.com/android/repository/build-tools_r35_linux.zip";
    sha256 = "120xavhq2k60akm0pq7zsm4vjhv5dgd0q2yhs07b7f1fj5k4jfmx"; # build-tools;35.0.0 (zip top dir: android-15)
  };
  platform35Zip = pkgs.fetchurl {
    url = "https://dl.google.com/android/repository/platform-35_r02.zip";
    sha256 = "1q68n1d85p5hivmhwv5hq5vbqipjjl34mhds8y5a2f0vs35cm209"; # platforms;android-35 r2
  };
  emulatorZip = pkgs.fetchurl {
    url = "https://dl.google.com/android/repository/emulator-linux_x64-16970787.zip";
    sha256 = "09ifqps2z2i9ka4bh76r9dbqa3n43lryaqbqmcv23id9v14m6h54"; # emulator 37.3.10 (build 16970787)
  };

  android-sdk = pkgs.stdenv.mkDerivation {
    pname = "android-sdk";
    version = "35.0.0-2026-12-21";

    nativeBuildInputs = [ pkgs.unzip pkgs.patchelf ];

    buildCommand = lib.concatStringsSep "\n" ([
      ''
        set -euo pipefail
        mkdir -p "$out"

        # place_zip <zip> <dest-relative-to-$out>
        # Every Google SDK zip carries exactly one top-level directory whose
        # name does NOT match the SDK layout (cmdline-tools, platform-tools,
        # android-15, android-35, emulator); move it onto the canonical path.
        place_zip() {
          local zip="$1" dest="$out/$2" tmp
          tmp="$(mktemp -d)"
          "${pkgs.unzip}/bin/unzip" -q "$zip" -d "$tmp"
          mkdir -p "$(dirname "$dest")"
          local entries=("$tmp"/*)
          if [ "''${#entries[@]}" -eq 1 ] && [ -d "''${entries[0]}" ]; then
            mv "''${entries[0]}" "$dest"
          else
            mkdir -p "$dest"
            mv "$tmp"/* "$dest"/
          fi
          rm -rf "$tmp"
        }

        place_zip ${cmdlineToolsZip} cmdline-tools/latest
        place_zip ${platformToolsZip} platform-tools
        place_zip ${buildToolsZip} build-tools/35.0.0
        place_zip ${platform35Zip} platforms/android-35
      ''
    ] ++ lib.optionals cfg.android.withEmulator [
      ''
        place_zip ${emulatorZip} emulator
      ''
    ] ++ [
      ''
        # License acceptance hashes (what sdkmanager checks before installing).
        # android-sdk-license carries both the classic and the 2023+ hash.
        mkdir -p "$out/licenses"
        printf '\n24333f8a63b6825ea9c5514f83c2829b004d1fee\nd56f5187479451eabf01fb78af6dfcb131a6481e\n' \
          > "$out/licenses/android-sdk-license"
        printf '\n84831b9409646a918e30573bab4c9c91346d8abd\n' \
          > "$out/licenses/android-sdk-preview-license"
        printf '\n601085b94cd77f0b54ff86406957099ebe79c4d6\n' \
          > "$out/licenses/android-googletv-license"

        # zipalign needs the unversioned "libc++.so", which nixpkgs' libcxx
        # ships as a linker script; point the NEEDED entry at the real ELF.
        "${pkgs.patchelf}/bin/patchelf" \
          --replace-needed libc++.so libc++.so.1 \
          "$out/build-tools/35.0.0/zipalign"

        # CLI surface: plain ELF binaries are symlinked; Google's shell
        # scripts (sdkmanager, avdmanager, apksigner, emulator) compute their
        # home from $0, so they need exec wrappers around the real paths.
        mkdir -p "$out/bin"
        ln -s "$out/platform-tools/adb" "$out/bin/adb"
        ln -s "$out/platform-tools/fastboot" "$out/bin/fastboot"
        ln -s "$out/build-tools/35.0.0/aapt2" "$out/bin/aapt2"
        ln -s "$out/build-tools/35.0.0/zipalign" "$out/bin/zipalign"

        wrap_script() { # wrap_script <name> <real-path>
          printf '#!/bin/sh\nexec "%s" "$@"\n' "$2" > "$out/bin/$1"
          chmod +x "$out/bin/$1"
        }
        wrap_script sdkmanager "$out/cmdline-tools/latest/bin/sdkmanager"
        wrap_script avdmanager "$out/cmdline-tools/latest/bin/avdmanager"
        wrap_script apksigner "$out/build-tools/35.0.0/apksigner"
      ''
    ] ++ lib.optionals cfg.android.withEmulator [
      ''
        wrap_script emulator "$out/emulator/emulator"
      ''
    ] ++ [
      ''
        # Fail clearly if the layout is not what we expect (principle 13).
        test -x "$out/platform-tools/adb"
        test -x "$out/build-tools/35.0.0/aapt2"
        test -x "$out/build-tools/35.0.0/zipalign"
        test -f "$out/platforms/android-35/android.jar"
        test -x "$out/cmdline-tools/latest/bin/sdkmanager"
        ${lib.optionalString cfg.android.withEmulator ''test -x "$out/emulator/emulator"''}
      ''
    ]);
  };

  # Seeds a WRITABLE SDK root (symlinks to the read-only store components,
  # real licenses/ + system-images/ dirs) so sdkmanager can install system
  # images and avdmanager/emulator can do their per-user work.
  rea-sdk-init = pkgs.writeShellScriptBin "rea-sdk-init" ''
    set -eu
    SDK="''${1:-$HOME/Android/Sdk}"
    SRC="${android-sdk}"

    if [ -d "$SDK" ] && [ ! -L "$SDK" ] && [ -n "$(ls -A "$SDK" 2>/dev/null)" ]; then
      echo "warning: $SDK exists and is not empty." >&2
      echo "If it is an old imperative SDK, remove it first (rm -rf \"$SDK\")." >&2
      echo "Existing real directories are left untouched; only missing components are linked." >&2
    fi

    mkdir -p "$SDK"
    for d in cmdline-tools platform-tools build-tools platforms emulator; do
      if [ -e "$SRC/$d" ] && [ ! -e "$SDK/$d" ]; then
        ln -s "$SRC/$d" "$SDK/$d"
        echo "linked $d"
      fi
    done
    # licenses must be writable: sdkmanager records acceptances there.
    if [ ! -e "$SDK/licenses" ]; then
      cp -r "$SRC/licenses" "$SDK/licenses"
      echo "copied licenses"
    fi
    mkdir -p "$SDK/system-images"

    cat <<EOF

    Seeded writable SDK root: $SDK

    One-time setup (Android TV emulator):
      export ANDROID_HOME="$SDK"
      sdkmanager "system-images;android-36;android-tv;x86_64"
      avdmanager create avd -n tv1080p -k "system-images;android-36;android-tv;x86_64" -d tv_1080p
      emulator -avd tv1080p -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect &
      adb wait-for-device

    Note: plain builds should keep ANDROID_HOME=${android-sdk}
    (the read-only store SDK, already set system-wide). Only override it for
    system-image installs and AVD/emulator work, as above.
    EOF
  '';

in
{
  config = lib.mkIf enabled {
    # Google's SDK binaries are generic-Linux ELF; nix-ld provides the loader
    # and library path system-wide. The list merges with nix-ld's defaults
    # (glibc via shim, stdenv.cc.cc, zlib, ...); libcxx covers zipalign.
    programs.nix-ld = {
      enable = true;
      libraries = [ pkgs.libcxx ];
    };

    environment.systemPackages =
      [ android-sdk rea-sdk-init ]
      ++ lib.optionals cfg.android.withStudio [ pkgs.android-studio ];

    environment.sessionVariables.ANDROID_HOME = "${android-sdk}";
  };
}