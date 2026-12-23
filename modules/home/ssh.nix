{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (import ../../common/wireguard/nodes.nix) nodes;
  pemHosts = [
    "core1"
    "desk1"
    "oracle1"
    "oracle2"
    "oracle3"
    "nas1"
  ];

  # Add this SOPS file only after backing up existing PEMs on both Macs.
  pemFile = ../../secrets/ssh.yaml;
in
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = [ "~/.orbstack/ssh/config" ];
    settings =
      lib.genAttrs
        (lib.remove config.wireguard.spoke.name (
          pemHosts
          ++ [
            "mac2"
            "mini1"
          ]
        ))
        (
          name:
          let
            usePem = builtins.elem name pemHosts;
          in
          {
            HostName = nodes.${name}.ipv6;
            User = if name == "mac2" then "jetty" else "jaehong21";
            IdentityFile = if usePem then "~/.ssh/${name}.pem" else "~/.ssh/id_ed25519";
          }
          // lib.optionalAttrs usePem { SetEnv.TERM = "xterm-256color"; }
        );
  };

  sops.secrets = lib.optionalAttrs (builtins.pathExists pemFile) (
    lib.genAttrs (map (name: "ssh/${name}") pemHosts) (key: {
      sopsFile = pemFile;
      path = "${config.home.homeDirectory}/.ssh/${lib.removePrefix "ssh/" key}.pem";
      mode = "0600";
    })
  );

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
