# profiles/workstation/theming.nix
# Unified catppuccin theming across the three workstation DEs (XFCE base +
# KDE/Cinnamon GRUB specialisations).
#
# Strategy — a single catppuccin look (Mocha / Mauve, our darkest flavor) is
# applied through:
#   * catppuccin/nix NixOS modules for the boot/login screens (GRUB, SDDM);
#   * catppuccin/nix home-manager modules for cursors, KVantum (Qt), terminal
#     and Firefox — see home.nix;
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
in
{
  # catppuccin/nix global + NixOS integrations. `autoEnable` stays off so we
  # only pull the integrations we explicitly ask for (this module + home.nix).
  catppuccin = {
    enable = true;
    inherit flavor accent;
    autoEnable = false;

    grub.enable = true;
    sddm.enable = true;
  };

  # Theme sources. We install the *exact* variant we theme to (mocha/mauve)
  # so the per-DE pointers resolve. The catppuccin/nix modules reference these
  # same package outputs under the hood.
  environment.systemPackages = with pkgs; [
    (catppuccin-gtk.override {
      variant = flavor;
      accents = [ accent ];
    })
    (catppuccin-kde.override {
      flavour = [ flavor ];
      accents = [ accent ];
    })
    # Cursors are installed by the catppuccin/nix home-manager module
    # (home.pointerCursor), not here, to avoid a duplicate-package conflict.
    (catppuccin-papirus-folders.override {
      accent = accent;
      flavor = flavor;
    })
    # KVantum engine (Qt5 + Qt6) so the catppuccin KVantum theme renders.
    libsForQt5.qtstyleplugin-kvantum
    kdePackages.qtstyleplugin-kvantum
  ];
}
