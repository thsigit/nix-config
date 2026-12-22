# profiles/workstation/desktop.nix
# Single selector for the workstation desktop. All three desktop deltas are
# imported unconditionally but each wraps its definitions in
# `lib.mkIf (config.my.desktop == ...)`, so only the selected desktop is active.
# This avoids both overlapping desktop-manager options and `config`-in-`imports`
# recursion; GRUB specialisations simply override `my.desktop`.

{ lib, ... }:

{
  options.my.desktop = lib.mkOption {
    type = lib.types.enum [ "xfce" "kde" "cinnamon" ];
    default = "xfce";
    description = "Active workstation desktop, selectable via GRUB specialisations.";
  };

  imports = [
    ./xfce4.nix
    ./kde.nix
    ./cinnamon.nix
  ];
}
