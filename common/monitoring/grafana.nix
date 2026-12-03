# common/monitoring/grafana.nix
#
# Dashboards backed by Prometheus (provisioned datasource). Reach it at
# grafana.home.arpa. Import dashboard ID 1860 ("Node Exporter Full") for a
# ready-made view.
{ config, lib, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) domain;
in
{
  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = 3001;
        domain = "grafana.${domain}";
        root_url = "https://grafana.${domain}/";
      };
      analytics.reporting_enabled = false;
      # Both values come from sops via the $__file{} config provider.
      # admin_password is first-run only; the live credential is the DB row.
      security.secret_key = "$__file{${config.sops.secrets."grafana-secret-key".path}}";
      security.admin_user = "admin";
      security.admin_password = "$__file{${config.sops.secrets."grafana-admin-password".path}}";
    };
    provision = {
      enable = true;
      datasources.settings.datasources = [{
        name = "Prometheus";
        type = "prometheus";
        access = "proxy";
        url = "http://127.0.0.1:9095";
        isDefault = true;
        editable = false;
      }];
    };
  };

  services.caddy.services.grafana = { port = 3001; };
}
