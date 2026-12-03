# common/monitoring/ntfy.nix
#
# Self-hosted ntfy push notification server. All monitoring paths publish to
# the `homelab-alerts` topic; subscribe to it from the ntfy app (Android/iOS/
# web) at https://ntfy.home.arpa/homelab-alerts.
{ config, ... }:
let
  defaults = import ../../settings;
  inherit (defaults) domain;
in
{
  services.ntfy-sh = {
    enable = true;
    settings = {
      base-url = "https://ntfy.${domain}";
      listen-http = "127.0.0.1:2586";
      behind-proxy = true;
      cache-duration = "12h";
    };
  };

  services.caddy.services.ntfy = { port = 2586; };
}
