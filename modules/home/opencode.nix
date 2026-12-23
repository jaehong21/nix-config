{
  config,
  lib,
  nixConfigDir,
  ...
}:

let
  link = name: config.lib.file.mkOutOfStoreSymlink "${nixConfigDir}/home/config/opencode/${name}";
in
{
  home.activation.linkOpenCodeInstructions = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    (
      source_file="$HOME/.agents/AGENTS.md"
      target="$HOME"/.config/opencode/AGENTS.md
      if [[ -f "$source_file" && -d "$(dirname "$target")" ]]; then
        if [[ ! -e "$target" && ! -L "$target" ]]; then
          run ln -s "$source_file" "$target"
        elif [[ ! -L "$target" || ! "$target" -ef "$source_file" ]]; then
          echo "warning: keeping existing $target" >&2
        fi
      fi
    )
  '';

  xdg.configFile = {
    "opencode/opencode.jsonc".source = link "opencode.jsonc";
    "opencode/cli.json".source = link "cli.json";
  };
}
