# common/monitoring/prometheus.nix
#
# Metrics pipeline: node_exporter + smartctl_exporter -> Prometheus ->
# Alertmanager -> alertmanager-ntfy -> local ntfy.
#
# Ports (all bound to loopback, Caddy exposes the UIs):
#   9100  node_exporter
#   9633  smartctl_exporter
#   9095  Prometheus
#   9094  Alertmanager          (9093 is taken by linkding)
#   8000  alertmanager-ntfy
{ ... }:
{
  services.prometheus.exporters.node = {
    enable = true;
    port = 9100;
    listenAddress = "127.0.0.1";
    enabledCollectors = [ "systemd" "hwmon" "thermal_zone" "processes" ];
  };

  services.prometheus.exporters.smartctl = {
    enable = true;
    port = 9633;
    listenAddress = "127.0.0.1";
    devices = [ "/dev/sda" ];
  };

  services.prometheus = {
    enable = true;
    port = 9095;
    listenAddress = "127.0.0.1";
    stateDir = "prometheus";
    globalConfig.scrape_interval = "30s";
    ruleFiles = [ ./rules.yml ];
    scrapeConfigs = [
      {
        job_name = "node";
        static_configs = [ { targets = [ "127.0.0.1:9100" ]; } ];
      }
      {
        job_name = "smartctl";
        static_configs = [ { targets = [ "127.0.0.1:9633" ]; } ];
      }
      {
        job_name = "prometheus";
        static_configs = [ { targets = [ "127.0.0.1:9095" ]; } ];
      }
    ];
    alertmanagers = [
      { static_configs = [ { targets = [ "127.0.0.1:9094" ]; } ]; }
    ];
  };

  services.prometheus.alertmanager = {
    enable = true;
    port = 9094;
    listenAddress = "127.0.0.1";
    # Single node: the HA gossip listener also defaults to :9094 and would
    # collide with the HTTP listener. Disable clustering.
    extraFlags = [ "--cluster.listen-address=" ];
    configuration = {
      route = {
        receiver = "ntfy";
        group_by = [ "alertname" "instance" ];
        group_wait = "10s";
        group_interval = "5m";
        repeat_interval = "4h";
      };
      receivers = [{
        name = "ntfy";
        webhook_configs = [{ url = "http://127.0.0.1:8000"; }];
      }];
    };
  };

  services.prometheus.alertmanager-ntfy = {
    enable = true;
    settings = {
      http.addr = "127.0.0.1:8000";
      ntfy.baseurl = "http://127.0.0.1:2586";
      ntfy.notification.topic = "homelab-alerts";
      ntfy.notification.priority = ''status == "firing" ? "high" : "default"'';
    };
  };
}
