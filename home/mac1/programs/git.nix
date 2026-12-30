{
  pkgs,
  config,
  lib,
  ...
}:
{
  imports = [ ../../../modules/home/git.nix ];

  programs.lazygit = {
    enable = true;
    settings = {
      notARepository = "prompt"; # default
      os = {
        # open github web link with nushell
        # openLink = "nu -c 'start {{link}}'";
      };
      customCommands = [
        {
          key = "G";
          description = "Pick AI commit";
          command = "aicommit2 --confirm";
          context = "files";
          output = "terminal";
        }
      ];
    };
  };

  programs.git = {
    lfs.enable = true;
    settings = {
      # Keep Keychain access tied to Apple Git across Nix Git upgrades.
      credential."https://git.jaehong21.com".helper = [
        "" # Clear inherited helpers before selecting the stable executable.
        "/Library/Developer/CommandLineTools/usr/libexec/git-core/git-credential-osxkeychain"
      ];

      core = {
        pager = "less -F -X";
        # store exclude files in ~/.config/git/ignore
        excludesFile = "${config.xdg.configHome}/git/ignore";
      };
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    extensions = [
      pkgs.gh-markdown-preview
      pkgs.gh-stack
    ];

    settings = {
      aliases = {
        md = "markdown-preview";
      };
    };
  };

  # GUI apps such as Capy search /opt/homebrew/bin, not ~/.nix-profile/bin.
  # Keep a Homebrew-prefix symlink to the Nix gh when the directory is writable.
  home.activation.linkGhForGuiApps = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    brewBin="/opt/homebrew/bin"
    dest="$brewBin/gh"
    src="${config.programs.gh.package}/bin/gh"
    if [ -d "$brewBin" ] && [ -w "$brewBin" ]; then
      if [ -e "$dest" ] || [ -L "$dest" ]; then
        if [ -L "$dest" ]; then
          current="$(readlink "$dest")"
          case "$current" in
            /nix/store/*-gh-*/bin/gh)
              $DRY_RUN_CMD ln -sfn $VERBOSE_ARG "$src" "$dest"
              ;;
            *)
              echo "Skipping $dest: existing symlink is not nix gh ($current)" >&2
              ;;
          esac
        else
          echo "Skipping $dest: exists and is not a symlink" >&2
        fi
      else
        $DRY_RUN_CMD ln -sfn $VERBOSE_ARG "$src" "$dest"
      fi
    fi
  '';
}
