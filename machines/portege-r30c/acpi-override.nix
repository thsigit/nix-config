{ pkgs, ... }:

pkgs.runCommand "ssdt-ubtc-pld.cpio" {
  nativeBuildInputs = [ pkgs.cpio ];
}

  mkdir -p kernel/firmware/acpi
  cp /srv/repo/nix-lab/assets/acpi/ssdt-ubtc-pld.aml kernel/firmware/acpi/
  find kernel | cpio -o -H newc | gzip > $out
