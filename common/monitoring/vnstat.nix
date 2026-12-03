# common/monitoring/vnstat.nix
#
# Persistent per-interface bandwidth accounting (darkstat is live-only and
# resets on every restart). Query with `vnstat -i enp0s31f6`.
{ ... }:
{
  services.vnstat.enable = true;
}
