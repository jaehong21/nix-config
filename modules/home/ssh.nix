{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (import ../../common/wireguard/nodes.nix) nodes;
  localHost = config.wireguard.spoke.name;
  servers = [
    "core1"
    "oracle1"
    "oracle2"
    "oracle3"
    "desk1"
    "nas1"
  ];
  hosts = servers ++ [
    "mac1"
    "mini1"
  ];
in
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = lib.optional pkgs.stdenv.hostPlatform.isDarwin "~/.orbstack/ssh/config";
    settings = lib.genAttrs (lib.remove localHost hosts) (
      name:
      {
        HostName = nodes.${name}.ipv6;
        User = "jaehong21";
        IdentitiesOnly = true;
        UserKnownHostsFile = "${../../common/ssh/known_hosts}";
        StrictHostKeyChecking = "yes";
        UpdateHostKeys = false;
      }
      // lib.optionalAttrs (builtins.elem name servers) { SetEnv.TERM = "xterm-256color"; }
      // (
        if name == "nas1" then
          {
            IdentityFile = "~/.ssh/nas1.pem";
            HostKeyAlgorithms = "ssh-ed25519";
          }
        else
          {
            IdentityFile = "~/.ssh/id_mldsa44_ed25519";
            KexAlgorithms = "mlkem768x25519-sha256";
            PubkeyAcceptedAlgorithms = "ssh-mldsa44-ed25519";
            HostKeyAlgorithms = "ssh-mldsa44-ed25519";
          }
      )
    );
  };

  # Synology DSM still uses the shared Ed25519 identity.
  sops.secrets."ssh/nas1" = {
    sopsFile = ../../secrets/ssh.yaml;
    path = "${config.home.homeDirectory}/.ssh/nas1.pem";
    mode = "0600";
  };

  # Keep device identities local. Never replace an existing key or orphaned public key.
  home.activation.ensureSshIdentity = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    (
      key="$HOME/.ssh/id_ed25519"
      if [[ ! -e "$key" && ! -L "$key" && ! -e "$key.pub" && ! -L "$key.pub" ]]; then
        umask 077
        run mkdir -p "$HOME/.ssh"
        run ${pkgs.openssh}/bin/ssh-keygen -q -t ed25519 -N "" -f "$key" </dev/null
      fi
    )
  '';
}
