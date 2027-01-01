{
  config,
  lib,
  nixConfigDir,
  pkgs,
  ...
}:

{
  imports = [
    ../mac1/mise.nix
    ../../modules/home/claude-code.nix
    ../../modules/home/opencode.nix
    ../mac1/secrets.nix
    ../mac1/programs/lsp.nix
    ../mac1/programs/starship.nix
    ../../modules/home/git.nix
    ../../modules/home/ssh.nix
    ../../modules/home/wireguard.nix
  ];

  wireguard.spoke.name = "mini1";

  xdg.configFile."homebrew/Brewfile".text = ''
    cask "tinycast"
    cask "orbstack"
    cask "scroll-reverser"
    cask "ardia-browser/tap/ardia"
    brew "wireguard-tools"
  '';

  home = {
    username = "jaehong21";
    homeDirectory = "/Users/${config.home.username}";
    stateVersion = "26.11";
    enableNixpkgsReleaseCheck = false;

    sessionVariables = {
      EDITOR = "nvim";
      GH_TELEMETRY = "false";
      DOCKER_BUILDKIT = "1";
      COMPOSE_DOCKER_CLI_BUILD = "1";
    };
    sessionPath = [
      "$HOME/bin"
      "$HOME/.local/bin"
      "/opt/homebrew/bin"
      "/opt/homebrew/sbin"
    ];

    packages = with pkgs; [
      # Persistent SSH sessions and host inspection
      tmux
      htop
      unixtools.watch

      # Search, data and HTTP
      fd
      ripgrep
      jq
      yq-go
      xh

      # Development
      forgejo-cli
      ghq
      just
      age
      sops
    ];
  };

  xdg.enable = true;
  # Keep the mini1 mise configuration editable without re-running Home Manager.
  xdg.configFile."mise/config.toml".source =
    config.lib.file.mkOutOfStoreSymlink "${nixConfigDir}/home/mini1/mise.toml";

  # Homebrew manages the desktop apps.
  targets.darwin.copyApps.enable = false;
  targets.darwin.linkApps.enable = false;

  programs = {
    home-manager.enable = true;
    nh = {
      enable = true;
      homeFlake = nixConfigDir;
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    gh = {
      enable = true;
      gitCredentialHelper.enable = true;
    };
    lazygit.enable = true;

    starship.settings.format = lib.mkForce "$hostname\${env_var.ZMX_SESSION}$directory$git_branch$git_status\n$character";
    bat = {
      enable = true;
      config = {
        paging = "never";
        style = "plain";
      };
    };
    lsd.enable = true;
    fzf.enable = true;
    zoxide = {
      enable = true;
      options = [ "--cmd j" ];
    };
    zsh = {
      enable = true;
      dotDir = config.home.homeDirectory;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;

      profileExtra = ''
        if [[ -r "$HOME/.orbstack/shell/init.zsh" ]]; then
          source "$HOME/.orbstack/shell/init.zsh"
        fi
      '';

      shellAliases = {
        cat = "bat";
        n = "nvim";
        gl = "git pull";
        oc = "opencode";
        t = "tmux";
        z = "zmx";
        zd = "zmx detach";
        zh = "zmx history";
        zl = "zmx list";
      };
      # Load zmx completions after the shared mise activation.
      initContent = lib.mkOrder 2100 ''
        if [[ -n "$TTY" ]]; then
          export GPG_TTY="$TTY"
        fi
        if command -v zmx >/dev/null 2>&1; then
          eval "$(zmx completions zsh)"
        fi
        za() {
          if (( $# )); then
            zmx attach "$@"
          else
            local session
            session=$(zmx list --short | fzf --prompt='zmx attach> ') || return
            zmx attach "$session"
          fi
        }
      '';
    };
  };
}
