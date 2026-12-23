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

    # Note: catppuccin " Firefox is intentionally NOT enabled. The user already
    # has a real Firefox profile (~/.config/mozilla/firefox/fd6ODl6f.Profile 1)
    # and the HM-managed profile would clobber profiles.ini. Firefox's content
    # theming is left to the user/base theme.
  };

  # Explicitly enable the pointer cursor (the catppuccin cursors module sets its
  # name; this silences the HM deprecation warning).
  home.pointerCursor.enable = true;

  # Route Qt styling through KVantum so Qt apps pick up the catppuccin theme.
  qt = {
    enable = true;
    style.name = "kvantum";
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "thsigit";
      user.email = "th.sigit@gmail.com";
    };
  };

  # Home files: dotfiles-managed config (out-of-store symlinks into
  # /srv/repo/dotfiles) merged with the declarative GTK theme/icon/cursor files
  # (written with force so they win over any pre-existing unmanaged file).
  home.file = {
    # GTK theme/icon/cursor (catppuccin Mocha/Mauve). Written directly with
    # force rather than via the `gtk` HM module, which refuses to clobber real
    # settings.ini / .gtkrc-2.0 files.
    ".gtkrc-2.0" = {
      text = ''
        gtk-theme-name="catppuccin-mocha-mauve-standard"
        gtk-icon-theme-name="Papirus-Dark"
        gtk-cursor-theme-name="catppuccin-mocha-mauve-cursors"
        gtk-cursor-theme-size=24
      '';
      force = true;
    };
    ".config/gtk-3.0/settings.ini" = {
      text = ''
        [Settings]
        gtk-theme-name=catppuccin-mocha-mauve-standard
        gtk-icon-theme-name=Papirus-Dark
        gtk-cursor-theme-name=catppuccin-mocha-mauve-cursors
        gtk-cursor-theme-size=24
        gtk-application-prefer-dark-theme=true
      '';
      force = true;
    };
    ".config/gtk-4.0/settings.ini" = {
      text = ''
        [Settings]
        gtk-theme-name=catppuccin-mocha-mauve-standard
        gtk-icon-theme-name=Papirus-Dark
        gtk-cursor-theme-name=catppuccin-mocha-mauve-cursors
        gtk-cursor-theme-size=24
        gtk-application-prefer-dark-theme=true
      '';
      force = true;
    };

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
