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
  # install the package explicitly below. The with-all-plugins
  # variant bundles the Effects plugin (Ambient screen capture,
  # audio visualizer) and Hardware Sync plugin; services package
  # and systemPackages must name the same variant to avoid a
  # bin/openrgb collision in the system profile.
  services.hardware.openrgb = {
    enable = true;
    motherboard = "intel";
    package = pkgs.openrgb-with-all-plugins;
  };

  environment.systemPackages = with pkgs; [
    deskflowWithPortalClipboard
    cudatext
    openrgb-with-all-plugins
  ];
}
