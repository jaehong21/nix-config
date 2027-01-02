{
  config,
  inputs,
  lib,
  nixConfigDir,
  pkgs,
  ...
}:

{
  imports = [
    inputs.sops-nix.homeManagerModules.sops
    ../../modules/home/ssh.nix
    ../../modules/home/wireguard.nix
  ];

  home = {
    username = "jaehong21";
    homeDirectory = "/home/${config.home.username}";
    stateVersion = "26.11";
    packages = [ pkgs.age pkgs.ghq pkgs.sops pkgs.clang pkgs.lld ];
    sessionVariables.SOPS_AGE_KEY_FILE = config.sops.age.keyFile;
    # Omarchy owns the rest of the global Git configuration.
    activation.ghqRoot = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p "$HOME/repos"
      if ! ${pkgs.git}/bin/git config --global --get ghq.root >/dev/null; then
        run ${pkgs.git}/bin/git config --global ghq.root "$HOME/repos"
      fi
    '';
  };

  home.activation.launchHere = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.bash}/bin/bash "${nixConfigDir}/home/desk1/launch-here" --install
  '';

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = false;
    settings.git_protocol = "https";
  };
  programs.ssh.settings."github.com" = {
    User = "git";
    IdentityFile = "~/.ssh/github_mac1";
    IdentitiesOnly = true;
    StrictHostKeyChecking = "yes";
    UserKnownHostsFile = "${pkgs.writeText "github-known-hosts" ''
      github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl
    ''}";
  };
  # Share the signing identity while leaving Omarchy's Git file writable.
  xdg.configFile."git/desk1.inc".text =
    let
      git = (import ../../modules/home/git.nix { inherit config; }).programs.git;
    in ''
      [user]
        name = ${git.settings.user.name}
        email = ${git.settings.user.email}
        signingKey = ${git.signing.key}
      [gpg]
        format = ${git.signing.format}
        program = ${git.signing.signer}
      [commit]
        gpgSign = true
      [tag]
        gpgSign = true
      [credential "https://github.com"]
        helper =
        helper = !${config.programs.gh.package}/bin/gh auth git-credential
    '';
  home.activation.gitIdentity = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    inc="$HOME/.config/git/desk1.inc"
    if ! ${pkgs.git}/bin/git config --global --fixed-value --get include.path "$inc" >/dev/null; then
      run ${pkgs.git}/bin/git config --global --add include.path "$inc"
    fi
  '';

  targets.genericLinux = {
    enable = true;
    gpu.enable = false; # Omarchy manages the desktop and drivers.
  };
  xdg.enable = true;
  xdg.configFile."nix/nix.conf".text = ''
    experimental-features = nix-command flakes
  '';
  # Keep the desk1 mise bootstrap config editable without re-running Home Manager.
  xdg.configFile."mise/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${nixConfigDir}/home/desk1/mise.toml";

  programs.home-manager.enable = true;
  programs.nh = {
    enable = true;
    homeFlake = nixConfigDir;
    # Omarchy owns Bash startup, so login shells may not load hm-session-vars.sh.
    package = pkgs.writeShellScriptBin "nh" ''
      export NH_HOME_FLAKE="''${NH_HOME_FLAKE:-${nixConfigDir}}"
      exec ${pkgs.nh}/bin/nh "$@"
    '';
  };

  # Omarchy puts ~/.local/bin on PATH even for non-interactive SSH commands.
  home.file.".local/bin/nh".source = "${config.programs.nh.package}/bin/nh";

  sops = {
    defaultSopsFile = ../../secrets/encrypted.yaml;
    age.keyFile = "${config.xdg.configHome}/sops/age/keys-pq.txt";
  };
  wireguard.spoke.name = "desk1";
}
