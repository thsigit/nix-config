# common/rea-tools/general.nix
#
# General-purpose toolchain. Nothing here is REA- or Android-specific: a plain
# JVM/native development session wants exactly these.
#
# binutils is deliberately NOT re-added: it already ships via
# common/packages (environment.systemPackages) - single source of truth.
# tshark/capinfos likewise come from common/packages (programs.wireshark);
# REA is pointed at them via REA_TSHARK_COMMAND (see README.md).

{ config, lib, pkgs, ... }:

let
  cfg = config.services.rea-tools;
  enabled = cfg.enable && cfg.general.enable;
in
{
  config = lib.mkIf enabled {
    environment.systemPackages = with pkgs; [
      # JDK 21: runs Gradle/AGP, sdkmanager/avdmanager, jadx, and REA's
      # managed-code analysis. Headless flavour: no desktop libs, full tools.
      jdk21_headless

      # System Gradle for general JVM builds. Projects that pin their own
      # Gradle wrapper keep doing so; this is the fallback/CLI tool.
      gradle

      # ELF inspection/repair. Used by developers and available to derivations
      # that need to fix generic-Linux binaries (see android.nix).
      patchelf
    ];
  };
}