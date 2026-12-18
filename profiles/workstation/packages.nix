# profiles/workstation/packages.nix

{ config, pkgs, googleDriveVideoHelper, ... }:

let
  # Nixpkgs ships libportal 0.9.1, but deskflow's portal clipboard API
  # (xdp_session_request_clipboard) requires libportal >= 0.10. Without this
  # override, clipboard is compiled out on Wayland and cross-OS copy/paste
  # breaks. See nix-journal 2026-12-14-kde-plasma-6-...-deskflow-sddm.md.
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
    deskflowWithPortalClipboard
    cudatext
  ];
}
