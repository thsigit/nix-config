# profiles/workstation/packages.nix

{ config, pkgs, ... }:

{
  programs.firefox.enable = true;

  environment.systemPackages = with pkgs; [
    deskflow
    cudatext
  ];
}
