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

    # Note: catppuccin.xfce4-terminal is intentionally NOT enabled. Its module
    # installs an xfconf activation hook (xfconf-query over a session dbus) that
    # fails at boot on Cinnamon/KDE and breaks home-manager-sigit.service. The
    # Mocha terminal colors are instead written declaratively via xdg.configFile
    # ("xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml") below.

    # Note: catppuccin Firefox is intentionally NOT enabled. The user already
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

    # Declarative xfce4-terminal Mocha palette (replaces the catppuccin
    # xfce4-terminal module's xfconf-query activation). Preserves the user's
    # existing font/misc settings alongside the catppuccin colors.
    ".config/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml" = {
      force = true;
      text = ''
        <?xml version="1.1" encoding="UTF-8"?>

        <channel name="xfce4-terminal" version="1.0">
          <property name="font-name" type="string" value="Monospace 11"/>
          <property name="misc-menubar-default" type="bool" value="true"/>
          <property name="misc-borders-default" type="bool" value="true"/>
          <property name="misc-toolbar-default" type="bool" value="true"/>
          <property name="misc-show-unsafe-paste-dialog" type="bool" value="false"/>
          <property name="color-background" type="string" value="#1e1e2e"/>
          <property name="color-cursor" type="string" value="#f5e0dc"/>
          <property name="color-cursor-foreground" type="string" value="#11111b"/>
          <property name="color-cursor-use-default" type="bool" value="false"/>
          <property name="color-foreground" type="string" value="#cdd6f4"/>
          <property name="color-palette" type="string" value="#45475a;#f38ba8;#a6e3a1;#f9e2af;#89b4fa;#f5c2e7;#94e2d5;#bac2de;#585b70;#f38ba8;#a6e3a1;#f9e2af;#89b4fa;#f5c2e7;#94e2d5;#a6adc8"/>
          <property name="color-selection" type="string" value="#cdd6f4"/>
          <property name="color-selection-background" type="string" value="#585b70"/>
          <property name="color-selection-use-default" type="bool" value="false"/>
          <property name="tab-activity-color" type="string" value="#fab387"/>
        </channel>
      '';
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
