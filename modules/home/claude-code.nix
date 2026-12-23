{ lib, ... }:

{
  home.activation.linkClaudeCodeInstructions = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    (
      source_file="$HOME/.agents/AGENTS.md"
      target="$HOME"/.claude/CLAUDE.md
      if [[ -f "$source_file" && -d "$(dirname "$target")" ]]; then
        if [[ ! -e "$target" && ! -L "$target" ]]; then
          run ln -s "$source_file" "$target"
        elif [[ ! -L "$target" || ! "$target" -ef "$source_file" ]]; then
          echo "warning: keeping existing $target" >&2
        fi
      fi
    )
  '';
}
