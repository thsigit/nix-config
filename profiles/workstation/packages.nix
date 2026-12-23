# profiles/workstation/packages.nix

{ config, pkgs, googleDriveVideoHelper, ... }:

let
  # Nixpkgs ships libportal 0.9.1, but deskflow's portal clipboard API
  # (xdp_session_request_clipboard) requires libportal >= 0.10. Without this
  # override, clipboard is compiled out on Wayland and cross-OS copy/paste
  # breaks. See journal 2026-12-14-kde-plasma-6-...-deskflow-sddm.md.
  libportal011 = pkgs.libportal.overrideAttrs (_old: {
    version = "0.11.0";
    src = pkgs.fetchFromGitHub {
      owner = "flatpak";
      repo = "libportal";
      rev = "0.11.0";
      hash = "sha256-9p1YniRgPxHGaV8hRwIyYaIrXDcXboq3kKHZ6xrJn70=";
    };
    patches = [ ];
  });
  deskflowWithPortalClipboard = pkgs.deskflow.override {
    libportal = libportal011;
  };
in

{
  programs.firefox = {
    enable = true;
    package = pkgs.firefox-esr;
    policies = {
      ExtensionSettings = {
        "drive-auth-fix@local" = {
          installation_mode = "force_installed";
          install_url = "file://${googleDriveVideoHelper}/google-drive-video-helper.xpi";
          updates_disabled = true;
        };
      };
      Preferences = {
        "xpinstall.signatures.required" = {
          Value = false;
          Status = "locked";
        };
      };
    };
  };

  environment.systemPackages = with pkgs; [
    # ------------------------------------------------------------------
    # Desktop-agnostic package set — installed unconditionally so every DE
    # (XFCE base + KDE/Cinnamon GRUB specialisations) has the same toolset.
    # Per-DE modules only add their own DE-specific bits. Nothing here is
    # auto-applied; themes/icons/cursors are simply *available* for manual
    # selection in each DE's settings.
    # ------------------------------------------------------------------

    # Themes / icons / cursors. The active catppuccin set (GTK/KDE/icons/
    # cursors) is installed by theming.nix with the exact Mocha/Mauve variant;
    # only the dark shell fallback themes stay here (e.g. Mint-Y-Dark for the
    # Cinnamon shell chrome).
    mint-themes
    mint-y-icons

    # Clipboard utilities (Wayland + X11).
    wl-clipboard
    xclip

    # Universal GTK app set (shared across all DEs).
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

    deskflowWithPortalClipboard
    cudatext
  ];
}
