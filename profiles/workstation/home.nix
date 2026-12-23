# profiles/workstation/home.nix
# Home-manager user config for sigit.
{ config, lib, pkgs, catppuccin, ... }:

let
  defaults = import ../../settings;
  inherit (defaults) user;
  homeDir = "/home/${user.name}";

  # Dotfiles working tree (out-of-store symlinks: live edits survive rebuilds;
  # edits land in the repo, commit them from /srv/repo/dotfiles).
  dotfiles = "/srv/repo/dotfiles";
in
{
  imports = [
    # catppuccin/nix home-manager module (provides programs.catppuccin).
    catppuccin.homeModules.catppuccin
  ];

  home = {
    username = user.name;
    homeDirectory = homeDir;
    stateVersion = "26.05";
    sessionPath = [
      "${config.home.homeDirectory}/.local/bin"
      "${config.home.homeDirectory}/bin"
    ];
  };

  programs.home-manager.enable = true;

  # catppuccin/nix home-manager integrations. Flavor/accent are set globally in
  # theming.nix (Mocha/Mauve); here we opt into the per-application ports.
  catppuccin = {
    enable = true;
    autoEnable = false;

    # Unified pointer cursor across every DE.
    cursors.enable = true;

    # Qt widgets (KDE dialogs, Bluetooth/network applets, etc.).
    kvantum.enable = true;

    # Shared terminal (the universal app set).
    xfce4-terminal.enable = true;

    # Firefox via the home-manager-managed profile below. `force` acknowledges
    # that the Firefox Color extension settings override the HM default.
    firefox = {
      enable = true;
      profiles.default = {
        enable = true;
        force = true;
      };
    };
  };

  # Explicitly enable the pointer cursor (the catppuccin cursors module sets its
  # name; this silences the HM deprecation warning).
  home.pointerCursor.enable = true;

  # Route Qt styling through KVantum so Qt apps pick up the catppuccin theme.
  qt = {
    enable = true;
    style.name = "kvantum";
  };

  # HM-managed Firefox profile for the catppuccin (Firefox Color) theme. No
  # profile exists yet on this host, so creating one is safe. Keep on ESR to
  # match the NixOS-level `programs.firefox` (packages.nix).
  programs.firefox = {
    enable = true;
    package = pkgs.firefox-esr;
    profiles.default = {
      id = 0;
      name = "default";
    };
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "thsigit";
      user.email = "th.sigit@gmail.com";
    };
  };

  # Dotfiles-managed config (out-of-store symlinks into /srv/repo/dotfiles).
  # Desktop-specific settings are not symlinked here: XFCE reads its defaults
  # from /etc/xdg via profiles/workstation/xfce4.nix and writes GUI overrides
  # into ~/.config/xfce4 as real user files.
  home.file = {
    ".config/gh/config.yml" = {
      source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/gh/config.yml";
      force = true;
    };
    # XDG autostart entries.
    ".config/autostart".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/autostart";
    ".config/mimeapps.list" = {
      source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/mimeapps.list";
      force = true;
    };
    ".config/gtk-3.0" = {
      source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/gtk-3.0";
      force = true;
    };
    ".config/wakectl".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/wakectl";
    ".config/cudatext".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/cudatext";
    ".config/Deskflow/Deskflow.conf".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.config/Deskflow.conf";
    "bin".source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/bin";
    # Manage .bashrc directly to avoid conflict with programs.bash
    ".bashrc" = {
      source = config.lib.file.mkOutOfStoreSymlink "${dotfiles}/.bashrc";
      force = true;
    };
  };
}
