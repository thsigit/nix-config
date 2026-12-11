{ ... }:
{
  # /srv is mounted via system/storage.nix (sda1 -> /srv). Bind /nix to /srv/nix
  # to move the Nix store/state off the small root partition (sda2).
  fileSystems."/nix" = {
    device = "/srv/nix";
    fsType = "none";
    options = [ "bind" ];
    neededForBoot = true;
  };
}
