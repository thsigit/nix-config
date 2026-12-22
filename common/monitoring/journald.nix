# common/monitoring/journald.nix
#
# Journal is already persistent (/var/log/journal). Cap its size so logs can
# never push the root filesystem (currently ~80% full) over the edge.
{ ... }:
{
  services.journald.settings.Journal = {
    SystemMaxUse = "500M";
    SystemKeepFree = "1G";
    MaxRetentionSec = "2week";
  };
}
