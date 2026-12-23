# profiles/workstation/cinnamon.nix
# Cinnamon desktop for the workstation profile. KDE config remains in
# ./kde.nix for rollback (switch the import in default.nix).

{ config, lib, pkgs, home-manager, ... }:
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

  # Unified catppuccin theming (Mocha/Mauve). Cinnamon persists its settings in
  # dconf, so apply them via gsettings on activation. The GTK/icon/cursor themes
  # are catppuccin; the Cinnamon *shell* chrome falls back to dark Mint-Y-Dark
  # (no official catppuccin shell port exists).
  home-manager.users.${user.name} = {
    home.activation.cinnamonThemeCatppuccin =
      home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        export GSETTINGS_BACKEND=dconf
        gsettings set org.cinnamon.desktop.interface gtk-theme "catppuccin-mocha-mauve-standard"
        gsettings set org.cinnamon.desktop.interface icon-theme "Papirus-Dark"
        gsettings set org.cinnamon.desktop.interface cursor-theme "catppuccin-mocha-mauve-cursors"
        gsettings set org.cinnamon.desktop.wm.preferences theme "catppuccin-mocha-mauve-standard"
        gsettings set org.cinnamon.theme name "Mint-Y-Dark"
      '';
  };
}
