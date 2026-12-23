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
  home.activation.linkOpenCodeInstructions =
    import ./link-agent-instructions.nix lib
      ".config/opencode/AGENTS.md";

  xdg.configFile = {
    "opencode/opencode.jsonc".source = link "opencode.jsonc";
    "opencode/cli.json".source = link "cli.json";
  };
}
