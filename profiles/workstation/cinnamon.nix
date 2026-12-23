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

  # Declarative Cinnamon theming: pin the shared Mint-Y look so it survives a
  # clean dconf / fresh user profile. Cursor = Bibata-Modern-Classic, icons =
  # Mint-Y-Sand, GTK/window app theme = Mint-Y-Aqua, WM decoration = Mint-Y,
  # and the Cinnamon shell/desktop-icon theme = Mint-Y-Dark-Aqua.
  # Applied via a home-manager activation running gsettings into the user dconf
  # database (the NixOS `programs.dconf` service is enabled above for Cinnamon).
  home-manager.users.${user.name} = {
    home.activation.cinnamonThemeStandardize =
      home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        export GSETTINGS_BACKEND=dconf
        gsettings set org.cinnamon.desktop.interface cursor-theme "Bibata-Modern-Classic"
        gsettings set org.cinnamon.desktop.interface icon-theme "Mint-Y-Sand"
        gsettings set org.cinnamon.desktop.interface gtk-theme "Mint-Y-Aqua"
        gsettings set org.cinnamon.desktop.wm.preferences theme "Mint-Y"
        gsettings set org.cinnamon.theme name "Mint-Y-Dark-Aqua"
      '';
  };
}
