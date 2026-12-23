{ config, nixConfigDir, ... }:

let
  link = name: config.lib.file.mkOutOfStoreSymlink "${nixConfigDir}/home/config/opencode/${name}";
in
{
  xdg.configFile = {
    "opencode/opencode.jsonc".source = link "opencode.jsonc";
    "opencode/cli.json".source = link "cli.json";
  };
}
