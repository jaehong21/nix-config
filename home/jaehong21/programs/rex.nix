{ config, nixConfigDir, ... }:

{
  xdg.configFile."rex/init.lua".source =
    config.lib.file.mkOutOfStoreSymlink "${nixConfigDir}/home/config/rex/init.lua";
}
