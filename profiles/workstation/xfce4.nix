# profiles/workstation/xfce4.nix
# XFCE desktop for the workstation profile (selected by `my.desktop = "xfce"`).
# Desktop defaults are installed under /etc/xdg/xfce4/xfconf/xfce-perchannel-xml
# from assets/xfce4-defaults; xfconfd merges them and writes GUI overrides into
# ~/.config/xfce4/xfconf/xfce-perchannel-xml as real user files. No symlink into
# /srv/repo/dotfiles, so a live xfconfd can never clobber the dotfiles repo.

{ config, lib, pkgs, home-manager, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) user;
  xfwm4Theme = import ./xfwm4-theme.nix { inherit pkgs; };
in
lib.mkIf (config.my.desktop == "xfce") {
  services.xserver = {
    enable = true;
    desktopManager = {
      xterm.enable = false;
      xfce.enable = true;
    };
    displayManager.lightdm.enable = true;
  };

  services.displayManager = {
    defaultSession = "xfce";
    autoLogin = {
      enable = true;
      user = user.name;
    };
  };

  programs.xfconf.enable = true;
  programs.thunar.enable = true;

  # Audio baseline (PipeWire + Pulse/ALSA compat for desktop use).
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  environment.systemPackages = with pkgs; [
    xfce4-whiskermenu-plugin
    xfce4-panel-profiles
    # XFCE has no native Bluetooth settings UI (unlike KDE's Bluetooth KCM or
    # Cinnamon's applet); blueman provides the manager GUI + tray applet on top
    # of the bluez stack enabled in system/bluetooth.nix.
    blueman
    xfwm4Theme
  ];

  # Panel 2 launcher .desktop files.
  # xfce4-panel mutates files in ~/.config/xfce4/panel/launcher-N/, so symlinks
  # into the read-only Nix store do not work: the panel discards them and resets
  # the items array to []. Install writable copies via home-manager activation.
  # Note: ~/.local/share/applications/xfce4-web-browser.desktop is generated
  # declaratively above (xdg.desktopEntries) as a proper Firefox ESR entry, so
  # Whisker/launchers get Firefox ESR instead of the stock exo-open stub.
  home-manager.users.${user.name} = {
    # Mirror the stock `xfce4-web-browser.desktop` (the exo-open stub from
    # xfce4-settings) into XDG_DATA_HOME/applications so the user copy is
    # identical to the system default and survives rebuilds. The canonical
    # content lives in assets/xfce4-defaults/xfce4-web-browser.desktop (kept
    # byte-identical to the packaged stub).
    home.file.".local/share/applications/xfce4-web-browser.desktop".source =
      ../../assets/xfce4-defaults/xfce4-web-browser.desktop;

    # Per-user xfconf settings as declarative files (force). We deliberately do
    # NOT use HM's `xfconf.settings` here: that activates via xfconf-query over a
    # session dbus, which races/fails at boot (and even ran on KDE), fatally
    # breaking home-manager-sigit.service. Writing the channel XMLs directly is
    # deterministic and matches how kdeglobals is applied.
    #
    # NOTE: xfconfd may rewrite these files at runtime (user tweaks via GUI);
    # the next activation will restore the catppuccin defaults. This is the same
    # trade-off as the rest of our declarative theming.
    xdg.configFile."xfce4/xfconf/xfce-perchannel-xml/xsettings.xml" = {
      force = true;
      text = ''
        <?xml version="1.1" encoding="UTF-8"?>

        <channel name="xsettings" version="1.0">
          <property name="Net" type="empty">
            <property name="ThemeName" type="string" value="catppuccin-mocha-mauve-standard"/>
            <property name="IconThemeName" type="string" value="Papirus-Dark"/>
            <property name="DoubleClickTime" type="empty"/>
            <property name="DoubleClickDistance" type="empty"/>
            <property name="DndDragThreshold" type="empty"/>
            <property name="CursorBlink" type="empty"/>
            <property name="CursorBlinkTime" type="empty"/>
            <property name="SoundThemeName" type="empty"/>
            <property name="EnableEventSounds" type="empty"/>
            <property name="EnableInputFeedbackSounds" type="empty"/>
          </property>
          <property name="Xft" type="empty">
            <property name="DPI" type="empty"/>
            <property name="Antialias" type="empty"/>
            <property name="Hinting" type="empty"/>
            <property name="HintStyle" type="empty"/>
            <property name="RGBA" type="empty"/>
          </property>
          <property name="Gtk" type="empty">
            <property name="CanChangeAccels" type="empty"/>
            <property name="ColorPalette" type="empty"/>
            <property name="FontName" type="empty"/>
            <property name="MonospaceFontName" type="empty"/>
            <property name="IconSizes" type="empty"/>
            <property name="KeyThemeName" type="empty"/>
            <property name="MenuImages" type="bool" value="true"/>
            <property name="ButtonImages" type="bool" value="true"/>
            <property name="MenuBarAccel" type="empty"/>
            <property name="CursorThemeName" type="string" value="catppuccin-mocha-mauve-cursors"/>
            <property name="CursorThemeSize" type="int" value="24"/>
            <property name="DecorationLayout" type="empty"/>
            <property name="DialogsUseHeader" type="empty"/>
            <property name="TitlebarMiddleClick" type="empty"/>
            <property name="ColorScheme" type="string" value="prefer-dark"/>
          </property>
          <property name="Gdk" type="empty">
            <property name="WindowScalingFactor" type="empty"/>
          </property>
          <property name="Xfce" type="empty">
            <property name="SyncThemes" type="bool" value="true"/>
          </property>
        </channel>
      '';
    };

    # Mauve (#E0B0FF active / Mocha dark inactive) xfwm4 theme generated by
    # profiles/workstation/xfwm4-theme.nix (installed into systemPackages).
    xdg.configFile."xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml" = {
      force = true;
      text = ''
        <?xml version="1.1" encoding="UTF-8"?>

        <channel name="xfwm4" version="1.0">
          <property name="general" type="empty">
            <property name="theme" type="string" value="catppuccin-mocha-mauve-xfwm4"/>
            <property name="frame_opacity" type="int" value="100"/>
            <property name="inactive_opacity" type="int" value="100"/>
          </property>
        </channel>
      '';
    };

    home.activation.xfcePanelLaunchers =
      home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        # Copy the seed .desktop for each launcher, then make it writable.
        # xfce4-panel mutates these files; if they are read-only the panel
        # abandons them and spawns its own stock stub (resetting the items
        # array), which is the original regression.
        # Seed the per-user xfconf panel config from our defaults, but only when
        # the file is missing or is the bare skeleton that xfce4-panel writes on
        # a fresh start (all plugin types empty -> contains no whiskermenu).
        # If the panel has been configured (whiskermenu present) leave the user's
        # file alone so GUI customisations survive subsequent rebuilds.
        PANELDIR="$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"
        PANEL="$PANELDIR/xfce4-panel.xml"
        if [ ! -f "$PANEL" ] || ! grep -q 'value="whiskermenu"' "$PANEL" 2>/dev/null; then
          mkdir -p "$PANELDIR"
          cp "${../../assets/xfce4-defaults/xfce4-panel.xml}" "$PANEL"
          chmod u+w "$PANEL"
        fi

        # Seed each launcher directory with a writable copy of its .desktop
        # file ({ the panel mutates these in place and the items arrays reference
        # these filenames). Read-only files make the panel reset items to [].)
        for pair in launcher-13/17860240691.desktop launcher-14/17860240832.desktop launcher-15/17860241034.desktop launcher-16/17860241426.desktop launcher-17/17878340681.desktop; do
          dir="$HOME/.config/xfce4/panel/''${pair%/*}"
          file="$dir/''${pair##*/}"
          mkdir -p "$dir"
          if [ -L "$file" ] || [ ! -f "$file" ]; then
            rm -f "$file"
            cp "${../../assets/xfce4-defaults/launchers}/$pair" "$file"
          fi
          chmod u+w "$file"
        done
      '';
  };

  environment.xfce.excludePackages = with pkgs; [
    # mousepad: text editor = cudatext (universal, in packages.nix).
    # ristretto is no longer excluded - it is the shared universal image viewer.
    mousepad
  ];

  # System-wide xfconf channel defaults. xfconfd reads these from
  # XDG_CONFIG_DIRS and merges user overrides from ~/.config/xfce4.
  environment.etc = {
    # NixOS does not merge a package's $out/etc/xdg/autostart into the system
    # dir, so seed the blueman applet (tray icon in the panel systray) from
    # the package's own XDG autostart entry.
    "xdg/autostart/blueman.desktop".source =
      "${pkgs.blueman}/etc/xdg/autostart/blueman.desktop";
    "xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml".source =
      ../../assets/xfce4-defaults/xfce4-panel.xml;
    "xdg/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml".source =
      ../../assets/xfce4-defaults/xfwm4.xml;
    "xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml".source =
      ../../assets/xfce4-defaults/xfce4-desktop.xml;
    "xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml".source =
      ../../assets/xfce4-defaults/xsettings.xml;
    "xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-session.xml".source =
      ../../assets/xfce4-defaults/xfce4-session.xml;
  };
}
