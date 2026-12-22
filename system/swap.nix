# system/swap.nix
#
# Two-tier swap. Motivation: 15 GiB RAM on this box and the REA/Android
# toolchain (common/rea-tools) runs JVMs that scale with RAM — jadx caps at
# ~70% of physical memory (MaxRAMPercentage=70), Ghidra at ~25%. A jadx +
# Ghidra overlap can exceed 15 GiB; with no swap the kernel's answer is the
# OOM killer. Swap turns that into degradation instead.
#
#   1. zram (first tier) — compressed in-RAM swap. Absorbs bursts without
#      touching disk; ~7.5 GiB device (memoryPercent 50 of 15 GiB), zstd
#      typically holds 2-3x that in swapped pages. Its default priority (5,
#      see zramSwap.priority) keeps the kernel preferring it over disk.
#   2. /swapfile (second tier) — 8 GiB disk-backed overflow on / (sda2 ext4,
#      ~42G free). Last resort: slow, but bounded. NixOS creates and formats
#      it declaratively at activation (mkswap service, mode 0600) and adds the
#      fstab entry; no manual swapon/fallocate needed.
#
# Not in failsafe: that profile does not import ../../system by design.
{ config, lib, ... }:

{
  zramSwap = {
    enable = true;
    memoryPercent = 50;
    algorithm = "zstd";
  };

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192; # MiB
    }
  ];
}