# profiles/server/default.nix
{ config, lib, pkgs, ... }:

{
  imports = [
    ../../system
    ../../common
    # REA/Android toolchain (see common/rea-tools/README.md).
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