# profiles/workstation/kde.nix
# KDE Plasma 6 desktop for the workstation profile. This replaces the old
# XFCE4 desktop delta; the common/, ai-common/ and system/ layers are
# unchanged.
#
# Session choice: Wayland is the default. The Portege R30-C has Intel Skylake
# graphics, which Mesa/KWin drive natively under Wayland. The X11 session
# ("plasmax11") is still installed and selectable at login for anything that
# needs it; SDDM itself runs a KWin Wayland greeter (set up by the Plasma 6
# module).

{ config, lib, pkgs, home-manager, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) user;

  cursorTheme = "Bibata-Modern-Classic";
  sddmTheme = pkgs.sddm-astronaut;
in

lib.mkIf (config.my.desktop == "kde") {
  services.xserver.enable = true;
  services.desktopManager.plasma6.enable = true;

  services.displayManager = {
    # "plasma" is the KWin/Wayland session; "plasmax11" is the X11 fallback.
    defaultSession = "plasma";
    sddm = {
      enable = true;
      theme = "sddm-astronaut-theme";
      extraPackages = [ pkgs.qt6.qtmultimedia ];
    };
    autoLogin = {
      enable = true;
      user = user.name;
    };
  };

  # plasma-pa (the volume applet) is only pulled in when the PulseAudio
  # compatibility layer is enabled. PipeWire itself is enabled by the Plasma 6
  # module already; we add ALSA + PulseAudio compat for desktop audio.
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Skip Akonadi/PIM stack and the screen reader daemon; neither is used on
  # this single-user workstation.
  programs.kde-pim.enable = lib.mkForce false;
  services.orca.enable = lib.mkForce false;

  # Disable Baloo file indexing. The baloo packages are part of Plasma 6's
  # required set (not removable via excludePackages), but indexing itself is off.
  home-manager.users.${user.name} = _: {
    xdg.configFile."baloofilerc" = {
      force = true;
      text = lib.generators.toINI { } {
        "Basic Settings".Indexing-Enabled = false;
      };
    };
    xdg.configFile."ksplashrc" = {
      force = true;
      text = lib.generators.toINI { } {
        KSplash = {
          Theme = "None";
          Engine = "none";
        };
      };
    };
    # Standardize KDE on the shared Mint-Y look: icons -> Mint-Y-Sand, cursor ->
    # Bibata-Modern-Classic (via XCURSOR_THEME above), and tint the native KWin
    # accent toward Mint-Y-Aqua (#1f9ede = 31,158,222). Mint-Y has no KWin
    # decoration theme, so KDE's own window chrome stays native.
    home.activation.kdeGlobalsStandardize =
      home-manager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        KDF="$HOME/.config/kdeglobals"
        mkdir -p "$(dirname "$KDF")"
        touch "$KDF"
        if ! grep -q '^\[Icons\]' "$KDF"; then
          printf '\n[Icons]\nTheme=Mint-Y-Sand\n' >> "$KDF"
        fi
        # Only touch the exact values we own; leave the rest of the file intact.
        sed -i 's/^Theme=Vimix-ruby$/Theme=Mint-Y-Sand/' "$KDF"
        sed -i 's/^AccentColor=61,174,233$/AccentColor=31,158,222/' "$KDF"
      '';
  };

  environment.etc = {
    "xdg/kwinrc".text = lib.generators.toINI { } {
      Plugins.blurEnabled = false;
    };
    "xdg/kdeglobals".text = lib.generators.toINI { } {
      KDE.AnimationDurationFactor = 0;
    };
    "xdg/ksplashrc".text = lib.generators.toINI { } {
      KSplash = {
        Theme = "None";
        Engine = "none";
      };
    };
    "xdg/ksmserverrc".text = lib.generators.toINI { } {
      General.loginMode = "emptySession";
    };
  };

  environment.sessionVariables = {
    XCURSOR_THEME = cursorTheme;
    XCURSOR_SIZE = "24";
  };

  # Trim redundant KDE apps (the DE frameworks/shells stay). The universal GTK
  # app set below replaces them. Keep aurorae (window decorations) and
  # plasma-workspace-wallpapers (default wallpapers).
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    konsole
    gwenview
    kate
    dolphin
    elisa
    ark
    okular
    spectacle
    khelpcenter
    krdp
    ffmpegthumbs
    plasma-browser-integration
  ];

  environment.systemPackages = with pkgs; [
    bibata-cursors
    mint-themes
    mint-y-icons
    catppuccin-gtk
    catppuccin-kde
    catppuccin-kvantum
    catppuccin-cursors.frappeBlue
    sddmTheme
    vimix-icon-theme
    wl-clipboard
    # Universal app set (shared across all DEs).
    xfce4-terminal
    ristretto
    thunar
    parole
    xfce4-screenshooter
    xreader
    gnome-calculator
    gnome-calendar
    onboard
    remmina
  ];
}
