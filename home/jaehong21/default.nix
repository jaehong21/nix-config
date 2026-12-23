{ ... }:

{
  imports = [
    ./mise.nix
    ../../modules/home/claude-code.nix
    ../../modules/home/opencode.nix
    ./secrets.nix
    ./zsh.nix

    # programs
    ./programs/aicommit2.nix
    # ./programs/docker.nix
    ./programs/git.nix
    ./programs/hammerspoon.nix
    ./programs/helix.nix
    ./programs/homebrew.nix
    ./programs/kubernetes.nix
    ./programs/lsp.nix
    ./programs/mole.nix
    ./programs/nh.nix
    ./programs/nixpkgs.nix
    ./programs/rex.nix
    ../../modules/home/ssh.nix
    ./programs/starship.nix
    ./programs/wezterm.nix
    ./programs/wireguard.nix
  ];
}
