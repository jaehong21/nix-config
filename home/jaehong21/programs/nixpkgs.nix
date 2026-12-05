{ pkgs, ... }:

{
  # https://search.nixos.org/packages
  home.packages = with pkgs; [
    _1password-cli
    age
    ansible
    awscli2
    cloudflared
    dive
    duckdb
    exiftool
    fd
    ffmpeg
    forgejo-cli
    forgejo-runner
    fx
    gallery-dl
    ghq
    google-cloud-sdk
    grpcurl
    helix
    htop
    jq
    just
    mtr
    natscli
    nixpkgs-fmt
    pre-commit
    protobuf
    q
    ripgrep
    sd
    sops
    sshpass
    tmux
    unixtools.watch
    valkey
    watchexec
    witr
    xh
    yq-go
    zstd

    # https://github.com/golang-migrate/migrate/issues/1279#issuecomment-2905714815
    # https://github.com/NixOS/nixpkgs/blob/nixos-unstable/pkgs/by-name/go/go-migrate/package.nix#L51
    (go-migrate.overrideAttrs (oldAttrs: {
      tags = [
        "postgres"
        "sqlite3"
      ];
    }))
  ];
}
