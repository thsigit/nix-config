# common/monitoring/smartd.nix
#
# SMART disk health daemon. Failures/warnings are pushed straight to the
# local ntfy instance so they arrive even if Prometheus is down.
{ config, lib, pkgs, ... }:
let
  ntfyTopic = "homelab-alerts";
  notify = pkgs.writeShellScript "smartd-ntfy" ''
    ${pkgs.curl}/bin/curl -fsS \
      -H "Title: $SMARTD_SUBJECT" \
      -H "Tags: warning,floppy_disk" \
      -H "Priority: high" \
      --data-binary "$SMARTD_FULLMESSAGE" \
      http://127.0.0.1:2586/${ntfyTopic} || true
  '';
in
{
  services.smartd = {
    enable = true;
    autodetect = true;
    notifications = {
      wall.enable = false;
      mail.enable = false;
      x11.enable = false;
    };
    defaults.autodetected = "-a -m <nomailer> -M exec ${notify}";
  };
}
