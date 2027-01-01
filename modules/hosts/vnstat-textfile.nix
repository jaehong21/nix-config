{ pkgs, ... }:

{
  services.vnstat.enable = true;

  systemd.services.vnstat-textfile = {
    description = "Export vnStat TX history for Node Exporter";
    after = [ "vnstat.service" ];
    path = with pkgs; [
      vnstat
      jq
      coreutils
    ];
    serviceConfig = {
      Type = "oneshot";
      User = "vnstatd";
      Group = "vnstatd";
      StateDirectory = "node-exporter/textfile";
      ProtectSystem = "strict";
      ProtectHome = true;
      NoNewPrivileges = true;
      PrivateNetwork = true;
    };
    script = ''
      set -euo pipefail
      tmp=$(mktemp "$STATE_DIRECTORY/vnstat.XXXXXX")
      trap 'rm -f "$tmp"' EXIT
      vnstat -i enp0s6 --json | jq -er '
        .interfaces[] | select(.name == "enp0s6") |
        if (.traffic.day | length) == 0 or (.traffic.month | length) == 0 then
          error("Missing vnStat history")
        else
          "# TYPE vnstat_tx_bytes gauge",
          (.traffic | to_entries[] | select(.key == "day" or .key == "month") |
           .key as $period | .value[] |
           "vnstat_tx_bytes{device=\"enp0s6\",period=\"\($period)\",start=\"\(.timestamp)\"} \(.tx)"),
          "# TYPE vnstat_updated_seconds gauge",
          "vnstat_updated_seconds{device=\"enp0s6\"} \(.updated.timestamp)"
        end
      ' > "$tmp"
      chmod 0644 "$tmp"
      mv -f "$tmp" "$STATE_DIRECTORY/vnstat.prom"
    '';
  };

  systemd.timers.vnstat-textfile = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* *:10:00";
      OnBootSec = "2min";
      Persistent = true;
    };
  };
}
