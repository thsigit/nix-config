# common/storage/default.nix
{ ... }:
{
  imports = [
    ./samba.nix
    ./vsftpd.nix
  ];
}
