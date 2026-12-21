# common/rea-tools/default.nix
#
# REA / Android development toolchains.
#
# Why this bundle exists: REA (the reverse-engineering assistant) and Android
# app development need a pile of JDK-based and generic-Linux tooling that used
# to live as ad-hoc `nix profile install` entries plus an imperative
# ~/Android/Sdk. This module makes that toolchain declarative and splits it
# along one explicit boundary:
#
#   general.nix  -> GENERAL purpose: JDK 21, Gradle, patchelf. Plain JVM/native
#                   dev needs these; no REA or Android semantics attached.
#   android.nix  -> ANDROID-specific: the SDK derivation (cmdline-tools,
#                   platform-tools, build-tools 35, platform 35, emulator),
#                   programs.nix-ld so Google's generic-Linux binaries
#                   (aapt2, adb, emulator, ...) run on NixOS, and optionally
#                   Android Studio (desktop-only, unfree).
#   rea.nix      -> REA-specific: jadx, plus the opt-in analysis suite
#                   (apktool, yara, sigrok-cli, binwalk, unblob, rizin,
#                   radare2, ghidra) REA's tools can be pointed at.
#
# Profiles opt in explicitly (the ai-common pattern): `server` gets the
# headless set, `workstation` adds Android Studio. `ai-gateway` stays lean.
# This module is NOT imported by common/default.nix.
#
# Two decisions worth knowing (details in README.md):
#  - NixOS compatibility uses programs.nix-ld rather than per-binary patchelf:
#    one switch covers aapt2/adb/emulator and any future SDK tool. The single
#    build-time patch is zipalign, whose NEEDED entry "libc++.so" points at a
#    linker script inside nixpkgs' libcxx; it is rewritten to libc++.so.1.
#  - The ~1.5 GB TV system image is deliberately NOT a store derivation:
#    Google's sys-img repository XML is not stably fetchable, and a system
#    image is per-user runtime state (like an AVD). The `rea-sdk-init` script
#    seeds a writable SDK root and prints the one-time commands.

{ config, lib, ... }:

{
  options.services.rea-tools = {
    enable = lib.mkEnableOption
      "the REA/Android development toolchain bundle (master switch)";

    general.enable = lib.mkEnableOption
      "the general-purpose toolchain: JDK 21, Gradle, patchelf";

    android = {
      enable = lib.mkEnableOption
        "the Android SDK (cmdline-tools 12.0, platform-tools 37.0.3, build-tools 35.0.0, platform android-35) and programs.nix-ld";

      withEmulator = lib.mkEnableOption
        "the Android emulator binary (37.3.10). System images stay a documented runtime step - see README.md";

      withStudio = lib.mkEnableOption
        "Android Studio (desktop-only, unfree). Enable in desktop profiles only";
    };

    rea = {
      enable = lib.mkEnableOption "jadx, for REA's Android/DEX analysis";

      fullSuite = lib.mkEnableOption
        "the full REA analysis suite: apktool, yara, sigrok-cli, binwalk, unblob, rizin, radare2, ghidra";
    };
  };

  imports = [
    ./general.nix
    ./android.nix
    ./rea.nix
  ];
}