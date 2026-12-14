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

{ lib, pkgs, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) user;
in

{
  services.xserver.enable = true;
  services.desktopManager.plasma6.enable = true;

  services.displayManager = {
    # "plasma" is the KWin/Wayland session; "plasmax11" is the X11 fallback.
    defaultSession = "plasma";
    sddm.enable = true;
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
  };

  environment.sessionVariables = {
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
  };

  environment.systemPackages = with pkgs; [
    bibata-cursors
    vimix-icon-theme
    wl-clipboard
  ];
}
