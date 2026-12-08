{ ... }:

{
  imports = [ ../../../modules/home/wireguard.nix ];

  wireguard.spoke.name = "mac1";
}
