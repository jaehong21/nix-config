{ lib, pkgs, ... }:

let
  version = "0.94.0";
  digest = "sha256:9ba387bc644e3d391724be5adbef812f14db34ed997bd517f3b4b17401b893c2";
  # Keep the Electron sandbox profile in sync with the image.
  seccomp = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/openbot-hub/openbot/v${version}/docker/seccomp.json";
    hash = "sha256-ZlKJ5qHEEEX1UWbQsBmTySn3HfeOOjsmTzJSu44LPZ4=";
  };
in
{
  # The image runs as 1000:1000. Keep the database and its keyring together.
  systemd.tmpfiles.rules = [ "d /var/lib/openbot 0700 1000 1000 -" ];

  virtualisation.oci-containers.containers.openbot = {
    image = "ghcr.io/openbot-hub/openbot:${version}@${digest}";
    volumes = [ "/var/lib/openbot:/data" ];
    networks = [ "openbot" ];
    extraOptions = [
      "--cpus=2"
      "--memory=8g"
      "--shm-size=1g"
      "--stop-timeout=60"
      "--security-opt=no-new-privileges:true"
      "--security-opt=seccomp=${seccomp}"
      # OCI's default resolver shares the blocked metadata address.
      "--dns=1.1.1.1"
      "--dns=1.0.0.1"
    ];
  };

  systemd.services.docker-openbot = {
    # An in-app restart can exit successfully.
    serviceConfig.Restart = lib.mkForce "always";
    serviceConfig.RestartSec = "10s";

    preStart = ''
      bridgeOpt=com.docker.network.bridge.name
      if ! docker network inspect openbot >/dev/null 2>&1; then
        docker network create --driver bridge --opt "$bridgeOpt=br-openbot" openbot
      fi
      test "$(docker network inspect --format '{{index .Options "com.docker.network.bridge.name"}}' openbot)" = br-openbot

      # Only filter traffic from this bridge. Check forwarded destinations after DNAT.
      ${pkgs.nftables}/bin/nft -f - <<'NFT'
      destroy table inet openbot
      table inet openbot {
        chain input {
          type filter hook input priority -10; policy accept;
          iifname "br-openbot" drop
        }
        chain forward {
          type filter hook forward priority -10; policy accept;
          iifname "br-openbot" meta nfproto ipv6 drop
          iifname "br-openbot" oifname "wg0" ip daddr 10.77.0.0/24 accept
          iifname "br-openbot" ip daddr {
            0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8, 169.254.0.0/16,
            172.16.0.0/12, 192.0.0.0/24, 192.168.0.0/16, 198.18.0.0/15,
            224.0.0.0/4, 240.0.0.0/4
          } drop
        }
      }
      NFT
    '';
  };
}
