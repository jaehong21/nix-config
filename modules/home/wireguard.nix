{
  config,
  lib,
  pkgs,
  ...
}:

let
  mesh = import ../../common/wireguard/nodes.nix;
  hub = {
    inherit (mesh.nodes.${mesh.hub}) publicKey;
    endpointSecret = "wireguard/${mesh.hub}/endpoint";
  };
  spokeNames = lib.attrNames (lib.filterAttrs (_: node: !(node.server or false)) mesh.nodes);

  spoke = config.wireguard.spoke;
  keySecret = "wireguard/${spoke.name}/private_key";
  keyPath = config.sops.secrets.${keySecret}.path;
  endpointPath = config.sops.secrets.${hub.endpointSecret}.path;

  dir = "${config.xdg.configHome}/wireguard";
  label = "com.jaehong21.wireguard.wg0";
  brewBin = "/opt/homebrew/bin";
  path = "${brewBin}:/usr/bin:/bin:/usr/sbin:/sbin";

  wg0 = pkgs.writeShellScriptBin "wg0" ''
    set -euo pipefail
    export PATH=${path}
    conf=${dir}/wg0.conf
    case "''${1:-status}" in
      up) sudo env PATH=$PATH ${dir}/up.sh ;;
      down) sudo env PATH=$PATH wg-quick down "$conf" ;;
      reload) sudo env PATH=$PATH wg-quick down "$conf" || true; sudo env PATH=$PATH ${dir}/up.sh ;;
      status) sudo wg show ;;
      install-daemon)
        sudo install -m 644 -o root -g wheel ${dir}/${label}.plist /Library/LaunchDaemons/${label}.plist
        sudo launchctl bootout system/${label} 2>/dev/null || true
        sudo launchctl bootstrap system /Library/LaunchDaemons/${label}.plist
        ;;
      uninstall-daemon)
        sudo launchctl bootout system/${label} 2>/dev/null || true
        sudo rm -f /Library/LaunchDaemons/${label}.plist
        ;;
      *) echo "usage: wg0 [up|down|reload|status|install-daemon|uninstall-daemon]" >&2; exit 2 ;;
    esac
  '';
in
{
  options.wireguard.spoke = {
    name = lib.mkOption {
      type = lib.types.enum spokeNames;
      description = "Spoke name in common/wireguard/nodes.nix; the private key is read from sops `wireguard/<name>/private_key`.";
    };
    ipv4 = lib.mkOption {
      type = lib.types.str;
      default = mesh.nodes.${spoke.name}.ipv4;
    };
    ipv6 = lib.mkOption {
      type = lib.types.str;
      default = mesh.nodes.${spoke.name}.ipv6;
    };
  };

  config = {
    sops.secrets.${keySecret} = { };
    sops.secrets.${hub.endpointSecret} = { };

    home.packages = [ wg0 ];

    xdg.configFile."wireguard/wg0.conf".text = ''
      [Interface]
      Address = ${spoke.ipv4}/32, ${spoke.ipv6}/128
      MTU = 1280
      PostUp = ${brewBin}/wg set %i private-key ${keyPath} peer ${hub.publicKey} endpoint "$(cat ${endpointPath})"

      [Peer]
      PublicKey = ${hub.publicKey}
      AllowedIPs = 10.77.0.0/24, fd77::/64
      PersistentKeepalive = 25
    '';

    xdg.configFile."wireguard/up.sh" = {
      executable = true;
      text = ''
        #!/bin/sh
        export PATH=${path}
        if [ -r /var/run/wireguard/wg0.name ] && wg show "$(cat /var/run/wireguard/wg0.name)" >/dev/null 2>&1; then
          exit 0
        fi
        for f in ${keyPath} ${endpointPath}; do
          [ -r "$f" ] || { echo "waiting for $f" >&2; exit 1; }
        done
        exec wg-quick up ${dir}/wg0.conf
      '';
    };

    xdg.configFile."wireguard/${label}.plist".text = lib.generators.toPlist { escape = true; } {
      Label = label;
      ProgramArguments = [
        "/bin/sh"
        "${dir}/up.sh"
      ];
      RunAtLoad = true;
      AbandonProcessGroup = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 30;
      StandardOutPath = "/var/log/wireguard-wg0.log";
      StandardErrorPath = "/var/log/wireguard-wg0.log";
    };
  };
}
