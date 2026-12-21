# common/rea-tools/rea.nix
#
# REA-specific analysis tools. These exist so REA's analyzer tools can be
# pointed at real binaries/APKs; a normal dev session does not need them.
#
# Version caveats (checked against REA's documented requirements, 2026-12):
#   - wabt is intentionally OMITTED: nixpkgs ships 1.0.41 but REA requires
#     >=1.0.42 <1.1.0. Add a pinned fetchurl/wrapper if REA's WASM inspection
#     is ever needed.
#   - unblob is intentionally OMITTED for now (failing test suite on 26.3.30;
#     REA verified against 26.6.x). See the TODO in the package list below.
#
# REA discovers external analyzers through REA_* environment variables
# (e.g. REA_TSHARK_COMMAND -> /run/current-system/sw/bin/tshark from
# common/packages, REA_YARA_COMMAND, REA_APKTOOL_COMMAND, REA_SIGROK_COMMAND,
# REA_RIZIN_COMMAND, REA_ADB_PATH). Everything listed here also lands on PATH,
# which REA auto-detects for most tools. Full list: REA's own documentation.

{ config, lib, pkgs, ... }:

let
  cfg = config.services.rea-tools;
  enabled = cfg.enable && cfg.rea.enable;
in
{
  config = lib.mkIf enabled {
    environment.systemPackages =
      [
        # DEX/APK/AAR decompiler - the core of REA's Android artifact analysis.
        pkgs.jadx
      ]
      ++ lib.optionals cfg.rea.fullSuite [
        pkgs.apktool      # resources/smali decoding
        pkgs.yara         # rule-based matching
        pkgs.sigrok-cli   # logic analyzer decoding (REA_SIGROK_COMMAND)
        pkgs.binwalk      # firmware/embedded signature scanning
        # TODO(unblob): deliberately NOT in the suite yet. nixpkgs 26.05 ships
        # 26.3.30 (REA verified against 26.6.x, not yet in this nixpkgs), and
        # its own test suite fails on this host even with the known-flaky
        # "test_extractall_ignores_gnu_timestamp_prefix" disabled (exact
        # follow-up failure not yet captured - build it alone with
        # `nix build -L <drv>` and read the log). It is a firmware-extraction
        # tool, so the Android/REA-Android workflows are unaffected meanwhile.
        # To re-add: bump to 26.6.x via overrideAttrs (fetchFromGitHub src +
        # cargoDeps hashes) or fix/suppress the failing test, then restore.
        pkgs.rizin        # REA_RIZIN_COMMAND
        pkgs.radare2      # alternative disassembler frontend
        pkgs.ghidra       # REA's Ghidra-based analysis provider
      ];
  };
}