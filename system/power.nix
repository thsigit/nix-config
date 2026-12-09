# system/power.nix
# Power/cpu governor. Machine-specific performance tuning.

{ config, lib, pkgs, ... }:
{
  # `powersave` lets the CPU idle down to ~400 MHz and burst to max on demand.
  # (`performance` pinned every core at max clock, running hot for no benefit.)
  powerManagement.cpuFreqGovernor = "powersave";

  # Proactively manage thermals: rein in turbo before the SoC gets too hot.
  services.thermald.enable = true;

  # Bias the energy/performance hint toward power saving on all cores.
  systemd.services.cpu-epp = {
    description = "Set CPU energy_performance_preference to balance_power";
    wantedBy = [ "multi-user.target" ];
    after = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for p in /sys/devices/system/cpu/cpufreq/policy*; do
        if [ -w "$p/energy_performance_preference" ]; then
          echo balance_power > "$p/energy_performance_preference"
        fi
      done
    '';
  };
}
