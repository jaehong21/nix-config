{ ... }:

{
  imports = [ ../../modules/wireguard.nix ];

  wireguard.spoke = {
    name = "mac1";
    ipv4 = "10.77.0.31";
    ipv6 = "fd77::31";
  };
}
