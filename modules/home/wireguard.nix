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

  interface = ''
    [Interface]
    Address = ${spoke.ipv4}/32, ${spoke.ipv6}/128
    MTU = 1280
  '';
  peer = ''
    [Peer]
    PublicKey = ${hub.publicKey}
    AllowedIPs = 10.77.0.0/24, fd77::/64
    PersistentKeepalive = 25
  '';

  # wg-quick runs before login, when the user's sops-nix runtime directory is absent.
  installLinux = pkgs.writeShellScript "install-wg0" ''
    set -euo pipefail
    export PATH=/usr/bin
    umask 077
    install -d -m 0700 /etc/wireguard
    tmp=$(mktemp /etc/wireguard/wg0.XXXXXX)
    trap 'rm -f "$tmp"' EXIT
    cat > "$tmp"
    # Never execute user-supplied wg-quick hooks as root.
    if grep -Eiq '^[[:space:]]*(PreUp|PostUp|PreDown|PostDown)[[:space:]]*=' "$tmp"; then
      echo "Unexpected wg-quick hook" >&2
      exit 1
    fi
    if [[ $(sed -n 's/^PrivateKey = //p' "$tmp" | wg pubkey) != '${
      mesh.nodes.${spoke.name}.publicKey
    }' ]]; then
      echo "WireGuard key does not match ${spoke.name}" >&2
      exit 1
    fi
    if ! cmp -s "$tmp" /etc/wireguard/wg0.conf; then
      mv "$tmp" /etc/wireguard/wg0.conf
      systemctl restart wg-quick@wg0
    fi
    systemctl enable --now wg-quick@wg0
  '';
  linuxWg0 = pkgs.writeShellScriptBin "wg0" ''
    set -euo pipefail
    export PATH=/usr/bin
    case "''${1:-status}" in
      apply)
        conf=${config.sops.templates."wg0.conf".path}
        stamp=${config.xdg.stateHome}/wireguard/wg0.sha256
        digest=$(sha256sum < "$conf")
        if [[ ! -f "$stamp" || $(cat "$stamp") != "$digest" ]] ||
           ! systemctl is-active --quiet wg-quick@wg0 ||
           ! systemctl is-enabled --quiet wg-quick@wg0; then
          sudo ${installLinux} < "$conf"
          mkdir -p "$(dirname "$stamp")"
          echo "$digest" > "$stamp"
        fi
        ;;
      up) sudo systemctl start wg-quick@wg0 ;;
      down) sudo systemctl stop wg-quick@wg0 ;;
      reload) sudo systemctl restart wg-quick@wg0 ;;
      status) sudo wg show wg0 ;;
      *) echo "usage: wg0 [apply|up|down|reload|status]" >&2; exit 2 ;;
    esac
  '';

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

  config = lib.mkMerge [
    {
      sops.secrets.${keySecret} = { };
      sops.secrets.${hub.endpointSecret} = { };
    }
    (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      sops.templates."wg0.conf".content = ''
        ${interface}PrivateKey = ${config.sops.placeholder.${keySecret}}

        ${peer}Endpoint = ${config.sops.placeholder.${hub.endpointSecret}}
      '';
      home.packages = [ linuxWg0 ];
      home.file.".local/bin/wg0".source = "${linuxWg0}/bin/wg0";
      home.activation.applyWireGuard = lib.hm.dag.entryAfter [ "reloadSystemd" "sops-nix" ] ''
        run ${linuxWg0}/bin/wg0 apply
      '';
    })
    (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.packages = [ wg0 ];

      xdg.configFile."wireguard/wg0.conf".text = ''
        ${interface}PostUp = ${brewBin}/wg set %i private-key ${keyPath} peer ${hub.publicKey} endpoint "$(cat ${endpointPath})"

      ''
      + peer;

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
    })
  ];
}
