{
  config,
  inputs,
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
    packages = [ pkgs.age ];
  };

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
