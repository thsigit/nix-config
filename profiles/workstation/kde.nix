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
in

lib.mkIf (config.my.desktop == "kde") {
  services.xserver.enable = true;
  services.desktopManager.plasma6.enable = true;

  services.displayManager = {
    # "plasma" is the KWin/Wayland session; "plasmax11" is the X11 fallback.
    defaultSession = "plasma";
    sddm = {
      enable = true;
      # Theme comes from the catppuccin module (theming.nix).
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
  # Cursor + unified catppuccin look.
  environment.sessionVariables = {
    XCURSOR_THEME = "catppuccin-mocha-mauve-cursors";
    XCURSOR_SIZE = "24";
  };

  home-manager.users.${user.name} = _: {
    # Per-user kdeglobals. This is what Plasma actually reads (it overrides the
    # /etc/xdg default), and the color-scheme name matches the installed
    # catppuccin-kde package ("CatppuccinMochaMauve").
    xdg.configFile."kdeglobals" = {
      force = true;
      text = lib.generators.toINI { } {
        General = {
          ColorScheme = "CatppuccinMochaMauve";
          Name = "Catppuccin Mocha Mauve";
        };
        Icons.Theme = "Papirus-Dark";
        KDE.AnimationDurationFactor = 0;
      };
    };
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
  };

  environment.etc = {
    "xdg/kwinrc".text = lib.generators.toINI { } {
      Plugins.blurEnabled = false;
    };
    "xdg/kdeglobals".text = lib.generators.toINI { } {
      General = {
        ColorScheme = "CatppuccinMochaMauve";
        Name = "Catppuccin Mocha Mauve";
      };
      Icons.Theme = "Papirus-Dark";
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

}
