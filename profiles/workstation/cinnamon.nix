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
  # are catppuccin; the Cinnamon *shell* chrome falls back to a dark Mint-Y
  # shell (no official catppuccin Cinnamon shell port exists).
  # User requested "Mint-Y-yaru" — not present on this system; using the
  # closest available dark-purple tint (Mint-Y-Dark-Purple) to match mauve.
  home-manager.users.${user.name} = {
    home.activation.cinnamonThemeCatppuccin =
      home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # Best-effort: don't fail the whole HM activation if gsettings/dbus isn't
        # available (runs as a systemd user service at boot). Use an absolute path
        # so PATH doesn't matter.
        export GSETTINGS_BACKEND=dconf
        if command -v ${pkgs.glib.bin}/bin/gsettings >/dev/null 2>&1; then
          ${pkgs.glib.bin}/bin/gsettings set org.cinnamon.desktop.interface gtk-theme "catppuccin-mocha-mauve-standard" || true
          ${pkgs.glib.bin}/bin/gsettings set org.cinnamon.desktop.interface icon-theme "Papirus-Dark" || true
          ${pkgs.glib.bin}/bin/gsettings set org.cinnamon.desktop.interface cursor-theme "catppuccin-mocha-mauve-cursors" || true
          ${pkgs.glib.bin}/bin/gsettings set org.cinnamon.desktop.wm.preferences theme "catppuccin-mocha-mauve-standard" || true
          ${pkgs.glib.bin}/bin/gsettings set org.cinnamon.theme name "Mint-Y-Dark-Purple" || true
        fi
      '';
  };
}
