{ config, lib, ... }:

let
  inherit (import ../../common/wireguard/nodes.nix) hub port nodes;

  cfg = config.jaehong21.wireguard;
  iface = "wg0";
  isHub = cfg.name == hub;

  isServer = node: node.server or false;
  servers = lib.filterAttrs (_: isServer) nodes;
  spokes = lib.filterAttrs (_: node: !isServer node) nodes;
  self = nodes.${cfg.name};

  hostIPs = node: [
    "${node.ipv4}/32"
    "${node.ipv6}/128"
  ];

  # Every other server is a direct peer; the hub also peers with every spoke.
  serverPeers = lib.attrNames (lib.filterAttrs (name: _: name != cfg.name) servers);
  peers = serverPeers ++ lib.optionals isHub (lib.attrNames spokes);

  # Non-hub servers reach the spokes through the hub.
  allowedIPsFor =
    name:
    hostIPs nodes.${name}
    ++ lib.optionals (!isHub && name == hub) (lib.concatMap hostIPs (lib.attrValues spokes));

  endpointSecret = name: "wireguard/${name}/endpoint";
in
{
  options.jaehong21.wireguard = {
    name = lib.mkOption {
      type = lib.types.enum (lib.attrNames servers);
      description = "This server's name in common/wireguard/nodes.nix.";
    };
    trustInterface = lib.mkEnableOption "accepting all incoming traffic on ${iface} in the firewall";
  };

  config = {
    sops.secrets = {
      "wireguard/${cfg.name}/private_key" = { };
    }
    // lib.genAttrs (map endpointSecret serverPeers) (_: { });

    networking.wireguard.interfaces.${iface} = {
      ips = [
        "${self.ipv4}/24"
        "${self.ipv6}/64"
      ];
      listenPort = port;
      privateKeyFile = config.sops.secrets."wireguard/${cfg.name}/private_key".path;
      peers = map (name: {
        inherit name;
        inherit (nodes.${name}) publicKey;
        allowedIPs = allowedIPsFor name;
      }) peers;
    };

    # Endpoints are public IPs, so they are read from sops at runtime instead of being
    # written into the nix store. This runs in each peer unit because the unit removes
    # and re-adds its peer whenever it restarts.
    systemd.services = lib.listToAttrs (
      map (
        name:
        lib.nameValuePair "wireguard-${iface}-peer-${name}" {
          postStart = ''
            wg set ${iface} peer "${nodes.${name}.publicKey}" endpoint "$(cat ${
              config.sops.secrets.${endpointSecret name}.path
            })"
          '';
        }
      ) serverPeers
    );

    boot.kernel.sysctl = lib.mkIf isHub {
      "net.ipv4.ip_forward" = 1;
      "net.ipv6.conf.all.forwarding" = 1;
    };

    networking.firewall = {
      allowedUDPPorts = [ port ];
      trustedInterfaces = lib.mkIf cfg.trustInterface [ iface ];
    };
  };
}
