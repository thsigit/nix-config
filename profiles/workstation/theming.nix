# profiles/workstation/theming.nix
# Unified catppuccin theming across the three workstation DEs (XFCE base +
# KDE/Cinnamon GRUB specialisations).
#
# Strategy — a single catppuccin look (Mocha / Mauve, our darkest flavor) is
# applied through:
#   * nixpkgs catppuccin packages wired by hand for the boot/login screens
#     (GRUB theme + splash, SDDM theme) — formerly the catppuccin/nix NixOS
#     modules;
#   * home-manager config for cursors and KVantum (Qt) — see home.nix;
#   * the catppuccin GTK/KDE packages wired into each DE's own setting surface:
#       XFCE -> assets/xfce4-defaults/xsettings.xml
#       Cinnamon -> dconf/gsettings (cinnamon.nix)
#       KDE -> kdeglobals (kde.nix)
#       GTK apps (all DEs) -> dotfiles ~/.config/gtk-3.0/settings.ini
#
# Known per-DE quirk: Cinnamon has no official catppuccin shell port, so its
# shell chrome falls back to the dark "Mint-Y-Dark" theme while its GTK/icon/
# cursor stay catppuccin.

{ config, lib, pkgs, ... }:
let
  flavor = "mocha";    # darkest catppuccin flavor
  accent = "mauve";    # neutral default accent

  # Theme packages for the boot/login screens (what the catppuccin/nix NixOS
  # modules used to set up for us).
  grubTheme = pkgs.catppuccin-grub.override { inherit flavor; };
  sddmTheme = pkgs.catppuccin-sddm.override { inherit flavor accent; };
in
{
  # Boot screen: GRUB theme + splash image (replicates catppuccin/nix's grub
  # module: theme dir, font.pf2 and background.png from the theme package).
  boot.loader.grub = {
    theme = grubTheme;
    font = "${grubTheme}/font.pf2";
    splashImage = "${grubTheme}/background.png";
  };

  # Login screen: SDDM theme. The package installs the theme under
  # share/sddm/themes/catppuccin-<flavor>-<accent>, which is the name SDDM
  # looks up (only the KDE specialisation actually runs SDDM; the option is
  # harmless on the XFCE/lightdm base).
  services.displayManager.sddm.theme = "catppuccin-${flavor}-${accent}";

  # Theme sources. We install the *exact* variant we theme to (mocha/mauve)
  # so the per-DE pointers resolve.
  environment.systemPackages = with pkgs; [
    (catppuccin-gtk.override {
      variant = flavor;
      accents = [ accent ];
    })
    (catppuccin-kde.override {
      flavour = [ flavor ];
      accents = [ accent ];
    })
    # Cursors are installed by the home-manager config (home.pointerCursor in
    # home.nix), not here, to avoid a duplicate-package conflict.
    (catppuccin-papirus-folders.override {
      accent = accent;
      flavor = flavor;
    })
    # SDDM login theme (KDE specialisation).
    sddmTheme
    # KVantum engine (Qt5 + Qt6) so the catppuccin KVantum theme renders.
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
  ];
}
