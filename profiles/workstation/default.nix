# profiles/workstation/default.nix
# Desktop front-end for the same physical machine as `server`
# (Toshiba Portege R30-C).
#
# Composition: `system/` + `common/` + `ai-common/` + the desktop delta
# (KDE Plasma, home-manager, desktop packages). As of 2026-10-05 it names those
# three directories itself rather than reaching them through `../ai-gateway`,
# so no profile in this repo imports another profile.
#
#   system/  +  common/  +  ai-common/  +  desktop
#     └───────────── shared ─────────────┘
#
# The roles still cascade — #system is the base, #server is that base as a
# headless box, #ai-gateway adds the AI stack, #workstation adds a desktop —
# but the *code* does not. Each profile lists the layers it wants. See
# AGENTS.md, "Layering".

{   home-manager, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) user;
in
{
  imports = [
    ../../system
    ../../common
    ../../ai-common
    # REA/Android toolchain (see common/rea-tools/README.md).
    ../../common/rea-tools
    home-manager.nixosModules.home-manager
    # Desktop selected by `my.desktop` (base = XFCE; KDE/Cinnamon via GRUB
    # specialisations below, or set my.desktop directly for a different base).
    ./desktop.nix
    ./packages.nix
    # Unified catppuccin theming across the three DEs (boot/login screens,
    # GTK/Kvantum/cursor + per-DE wiring), wired directly against nixpkgs
    # packages (no catppuccin/nix flake).
    ./theming.nix
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.${user.name} = import ./home.nix;
  };

  # Base generation is XFCE; GRUB offers KDE and Cinnamon as specialisations.
  specialisation = {
    kde.configuration = { my.desktop = "kde"; };
    cinnamon.configuration = { my.desktop = "cinnamon"; };
  };

  # The AP bundle is declared by `common/ap`, which is what defines the
  # `services.ap` option in the first place. Disabled here so the desktop
  # does not fight `system/networking.nix` over the wireless NIC.
  services.ap.enable = false;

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
