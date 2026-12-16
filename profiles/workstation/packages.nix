# profiles/workstation/packages.nix

{ config, pkgs, ... }:

let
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
  programs.firefox.enable = true;

  # OpenRGB (NixOS wiki): package alone does not set up udev rules
  # correctly, so enable the service (udev rules, i2c kernel modules
  # for Intel SMBus, openrgb systemd SDK server on port 6742) AND
  # install the package explicitly below.
  services.hardware.openrgb = {
    enable = true;
    motherboard = "intel";
  };

  environment.systemPackages = with pkgs; [
    deskflowWithPortalClipboard
    cudatext
    openrgb
  ];
}
