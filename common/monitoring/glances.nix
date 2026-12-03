# common/monitoring/glances.nix
#
# Live "top for the web" dashboard (current CPU/RAM/disk/net/processes). No
# history — that is Grafana/Prometheus. Bound to loopback, reached through
# Caddy at glances.home.arpa.
{ ... }:
{
  services.glances = {
    enable = true;
    port = 61208;
    extraArgs = [ "--webserver" "--bind" "127.0.0.1" ];
  };

  services.caddy.services.glances = { port = 61208; };
}
