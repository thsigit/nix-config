{ pkgs, ... }:

let
  acpiOverride = pkgs.runCommand "ssdt-ubtc-pld.cpio" {
    nativeBuildInputs = [ pkgs.cpio ];
  } ''
    mkdir -p kernel/firmware/acpi
    cp ${../../assets/acpi/ssdt-ubtc-pld.aml} kernel/firmware/acpi
    find kernel | cpio -o -H newc | gzip > $out
'';
in
  acpiOverride.outPath
