{ ... }:

{
  imports = [ ../../modules/wireguard.nix ];

  wireguard.spoke = {
    name = "mac2";
    ipv4 = "10.77.0.32";
    ipv6 = "fd77::32";
  };
}
