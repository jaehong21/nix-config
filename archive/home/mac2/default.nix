{ ... }:

{
  imports = [
    ./mise.nix
    ../../modules/home/opencode.nix
    ./secrets.nix
    ./zsh.nix

    # programs
    ./programs/aicommit2.nix
    ./programs/docker.nix
    ../jaehong21/programs/hammerspoon.nix # shared with mac1
    ./programs/git.nix
    ./programs/homebrew.nix
    ./programs/kubernetes.nix
    ./programs/lsp.nix
    ./programs/nh.nix
    ./programs/nixpkgs.nix
    ./programs/starship.nix
    ./programs/wezterm.nix
    ./programs/wireguard.nix
  ];
}
