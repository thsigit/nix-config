# profiles/server/default.nix
{ config, lib, pkgs, ... }:

{
  imports = [
    ../../system
    ../../common
    # REA/Android toolchain: headless set. Android Studio is desktop-only and
    # is enabled by the workstation profile instead (common/rea-tools/README.md).
    ../../common/rea-tools
  ];

  services.rea-tools = {
    enable = true;
    general.enable = true;
    android = {
      enable = true;
      withEmulator = false;
    };
    rea = {
      enable = true;
      fullSuite = true;
    };
  };
}