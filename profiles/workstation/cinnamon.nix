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

  # Trim redundant Cinnamon apps (the DE framework stays). Keep nemo (shell
  # integration) and file-roller (archive backend); keep the universal GTK apps
  # xreader/gnome-calculator/gnome-calendar/onboard (already part of the closure).
  environment.cinnamon.excludePackages = with pkgs; [
    gnome-terminal
    xviewer
    pix
    xed-editor
    celluloid
    gnome-screenshot
    bulky
    warpinator
  ];

  environment.systemPackages = with pkgs; [
    wl-clipboard
    xclip
    # Universal app set (shared across all DEs). xreader/gnome-calculator/
    # gnome-calendar/onboard/file-roller already present - keep, do not exclude.
    xfce4-terminal
    ristretto
    thunar
    parole
    xfce4-screenshooter
    remmina
  ];
}
