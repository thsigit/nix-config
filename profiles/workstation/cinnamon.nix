# profiles/workstation/cinnamon.nix
# Cinnamon desktop for the workstation profile. KDE config remains in
# ./kde.nix for rollback (switch the import in default.nix).

{ config, lib, pkgs, home-manager, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) user;
  cinnamonTheme = import ./cinnamon-theme.nix { inherit pkgs; };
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

  # Mauve (#E0B0FF active / Mocha dark inactive) Cinnamon window decorations.
  environment.systemPackages = [ cinnamonTheme ];

  # Unified catppuccin theming (Mocha/Mauve), applied declaratively via
  # home-manager's `dconf.settings` (writes ~/.config/dconf/user through
  # `dconf load` inside a private dbus-run-session, so it doesn't depend on the
  # graphical session's D-Bus — unlike a bare gsettings activation hook).
  # GTK/icon/cursor/wm point at the mauve-border catppuccin theme; the Cinnamon
  # *shell* chrome falls back to Mint-Y-Dark-Purple (no official catppuccin
  # Cinnamon shell port exists).
  home-manager.users.${user.name} = {
    dconf.settings = {
      "org/cinnamon/desktop/interface" = {
        gtk-theme = "catppuccin-mocha-mauve-borders";
        icon-theme = "Papirus-Dark";
        cursor-theme = "catppuccin-mocha-mauve-cursors";
      };
      "org/cinnamon/desktop/wm/preferences" = {
        theme = "catppuccin-mocha-mauve-borders";
      };
      "org/cinnamon/theme" = {
        name = "Mint-Y-Dark-Purple";
      };
    };
  };
}
