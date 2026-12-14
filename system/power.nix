# system/power.nix
# Thermal and CPU power management. The manual governor/EPP tuning applies
# only where no desktop power daemon owns the policy (i.e. power-profiles-
# daemon is off, as on the headless #server). Desktop profiles get PPD from
# the Plasma module and let it manage governor/EPP.

{ config, lib, ... }:
let
  manualPower = !config.services.power-profiles-daemon.enable;
in
{
  # `powersave` lets the CPU idle down to ~400 MHz and burst to max on demand.
  # (`performance` pinned every core at max clock, running hot for no benefit.)
  powerManagement.cpuFreqGovernor = lib.mkIf manualPower "powersave";

  # Proactively manage thermals: rein in turbo before the SoC gets too hot.
  services.thermald.enable = true;

  # Bias the energy/performance hint toward power saving on all cores.
  # Skipped when power-profiles-daemon is active to avoid fighting it.
  systemd.services.cpu-epp = lib.mkIf manualPower {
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
