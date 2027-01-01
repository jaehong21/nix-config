{ config, lib, ... }:

{
  home.shell.enableZshIntegration = true;

  programs.bat = {
    enable = true;
    config = {
      pager = "never";
      style = "plain";
    };
  };
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config = {
      global = {
        # log_format = "-";
        # log_filter = "^$";
        warn_timeout = "1m";
      };
    };
    enableZshIntegration = true;
  };
  programs.carapace = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.lsd = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    options = [ "--cmd j" ];
  };

  programs.zsh = {
    enable = true;
    dotDir = config.home.homeDirectory;

    # Completion is initialized manually below before loading antidote plugins.
    # Avoid Home Manager adding another compinit call.
    enableCompletion = false;
    autosuggestion.enable = false;
    syntaxHighlighting.enable = false;
    historySubstringSearch.enable = false;
    defaultKeymap = null;

    profileExtra = ''
      # OrbStack: command-line tools and integration
      source ~/.orbstack/shell/init.zsh 2>/dev/null || :
    '';

    initContent = lib.mkMerge [
      (lib.mkBefore ''
        # Make repeated `source ~/.zshrc` safe after global aliases have been set.
        unalias -- '-h' '--help' 'lg' 2>/dev/null || true

        # Start timer
        zmodload zsh/datetime
        zsh_start_time=$EPOCHREALTIME

        autoload -Uz compinit && compinit
      '')
      ''
        acs() {
          export AWS_PROFILE=$(aws configure list-profiles | fzf)
          echo "Switched to AWS profile: $AWS_PROFILE"
        }

        _zmx_select_session() {
          zmx list --short 2>/dev/null | fzf --prompt="$1"
        }

        za() {
          if [[ $# -gt 0 ]]; then
            zmx attach "$@"
            return
          fi

          local session
          session=$(_zmx_select_session 'zmx attach> ') || return
          [[ -n "$session" ]] || return
          zmx attach "$session"
        }

        zk() {
          if [[ $# -gt 0 ]]; then
            zmx kill "$@"
            return
          fi

          local session
          session=$(_zmx_select_session 'zmx kill> ') || return
          [[ -n "$session" ]] || return
          zmx kill "$session"
        }

        # wezterm
        # [ -f $HOME/.wezterm.zsh ] && source $HOME/.wezterm.zsh

        # tmux
        [ -f $HOME/.tmux.zsh ] && source $HOME/.tmux.zsh

        # krew
        export PATH="''${KREW_ROOT:-$HOME/.krew}/bin:$PATH"

        # fnox
        if command -v fnox >/dev/null 2>&1; then
          eval "$(fnox activate zsh)"
          add-zsh-hook -d zshexit _fnox_cleanup
        fi

        # Global aliases
        # alias -g -- -h='-h 2>&1 | bat --language=help --style=plain'
        # alias -g -- --help='--help 2>&1 | bat --language=help --style=plain'

        # television
        # eval "$(tv init zsh)"
      ''
      (lib.mkOrder 1100 ''
        if command -v zmx >/dev/null 2>&1; then
          eval "$(command zmx completions zsh)"
        fi
      '')
      (lib.mkOrder 9999 ''
        # End timer and calculate duration
        zsh_end_time=$EPOCHREALTIME
        if command -v bc >/dev/null 2>&1; then
          zsh_load_time=$(echo "$zsh_end_time - $zsh_start_time" | bc)
          echo "Zsh startup time: ''${zsh_load_time} seconds"
        fi

        # Keep the saved model on resume and respect explicit model choices.
        ocm() {
          local arg
          local -a defaults=(--model "fireworks-ai/accounts/fireworks/routers/deepseek-v4p1-flash-1214-ultrafast#low")
          for arg in "$@"; do
            case "$arg" in
              --) break ;;
              -c|--continue|-s|--session|--session=*|-m|--model|--model=*) defaults=(); break ;;
            esac
          done
          /usr/bin/env -C "$HOME/Work" opencode "''${defaults[@]}" "$@"
        }

        # Resume OpenCode only in the first pane of Rex Quick Terminal.
        if [[ -o login && -o interactive && -t 0 && -z $ZSH_EXECUTION_STRING && -n $REX_BLOCK && -z $OPENCODE_SESSION_ID ]] &&
           [[ -d $HOME/Work ]] && (( $+commands[opencode] && $+commands[rex] && $+commands[jq] )) &&
           rex session inspect "$REX_BLOCK" --json --timeout 2s 2>/dev/null |
             jq -e --arg block "$REX_BLOCK" '.label == "quick-terminal" and .windows[0].layers[0].blocks[0].block_id == $block' >/dev/null
        then
          exec /usr/bin/env -C "$HOME/Work" opencode -c
        fi
      '')
    ];

    shellAliases = {
      # list
      cat = "bat";
      n = "nvim";
      f = "cd $(fd --type directory --hidden --exclude .git | fzf)";

      # chezmoi
      cm = "chezmoi";
      cme = "chezmoi edit --apply";

      # shortcuts
      hb = "hibiscus";
      t = "tmux";
      # we = "wezterm";

      # code assistants
      ca = "codex-auth";
      # claude = "~/.local/bin/claude";
      cc = "claude --dangerously-skip-permissions";
      co = "codex --yolo";
      oc = "opencode";

      # zmx
      z = "zmx";
      zd = "zmx detach";
      zh = "zmx history";
      zl = "zmx list";

      # kubernetes
      k = "kubectl";
      i = "istioctl";
      kcs = "kubectl config use-context $(kubectl config get-contexts -o name | fzf)";

      # terraform
      tg = "terragrunt";
      tf = "terraform";

      # ansible
      an = "ansible";
      anp = "ansible-playbook";
      ang = "ansible-galaxy";
    };

    antidote = {
      enable = true;
      useFriendlyNames = true;
      plugins = [
        # Basic Zsh plugins
        # "jeffreytse/zsh-vi-mode"
        "zsh-users/zsh-autosuggestions kind:defer"
        "zdharma-continuum/fast-syntax-highlighting kind:defer"
        "Aloxaf/fzf-tab kind:defer"

        # Oh-my-zsh plugins
        "getantidote/use-omz"
        "ohmyzsh/ohmyzsh path:lib"

        # misc
        "ohmyzsh/ohmyzsh path:plugins/docker kind:defer"
        "ohmyzsh/ohmyzsh path:plugins/ssh kind:defer"
        "ohmyzsh/ohmyzsh path:plugins/colored-man-pages kind:defer"
        "ohmyzsh/ohmyzsh path:plugins/magic-enter"

        # git
        "ohmyzsh/ohmyzsh path:plugins/git"
        "ohmyzsh/ohmyzsh path:plugins/gh kind:defer"
      ];
    };
  };
}
