{ config, ... }:

{
  programs.gpg.enable = true;

  # https://nixos.wiki/wiki/Git
  programs.git = {
    enable = true;

    settings = {
      user = {
        name = "jaehong21";
        email = "dev@jaehong21.com";
      };

      init = {
        defaultBranch = "main";
      };

      fetch = {
        # auto-prune stale remote-tracking refs on fetch/pull
        prune = true;
      };

      ghq = {
        root = "${config.home.homeDirectory}/repos";
      };
    };

    signing = {
      format = "openpgp";
      signer = "gpg";
      # signer = "${config.home.homeDirectory}/.nix-profile/bin/gpg"; # path to signer binary
      # gpg --import private.key
      # gpg --list-secret-keys --keyid-format=long
      key = "5D40F4C4F02D860E";
      signByDefault = true;
    };
  };
}
