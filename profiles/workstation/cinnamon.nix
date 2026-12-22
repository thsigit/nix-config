# profiles/workstation/cinnamon.nix
# Cinnamon desktop for the workstation profile. KDE config remains in
# ./kde.nix for rollback (switch the import in default.nix).

{ config, lib, pkgs, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) user;
in
lib.mkIf (config.my.desktop == "cinnamon") {
  services.xserver = {
    enable = true;
    displayManager.lightdm.enable = true;
    desktopManager.cinnamon.enable = true;
  };

  services.displayManager = {
    defaultSession = "cinnamon";
    autoLogin = {
      enable = true;
      user = user.name;
    };
  };

  # Audio baseline (PipeWire + Pulse/ALSA compat for desktop use).
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Cinnamon/Nemo settings are stored via dconf.
  programs.dconf.enable = true;

  environment.systemPackages = with pkgs; [
    wl-clipboard
    xclip
  ];
}
