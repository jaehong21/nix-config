# WireGuard mesh nodes (public information only).
#
# - Servers (`server = true`) connect to each other directly (full mesh).
# - Other nodes are spokes that only peer with `hub`.
#
# IPv4 10.77.0.<family><index>: the tens digit is the node family and the ones digit
# is the node's number (core .1, oracle .1x, nas .2x, mac .3x, desk .4x, berry .5x,
# phone .6x, mini .7x).
# IPv6 uses the same number (fd77::<n>). `site` records where the node lives.
#
# Secrets in sops:
# - `wireguard/<name>/private_key`: every node except phones, whose keys are generated
#   in the WireGuard app and never leave the device
# - `wireguard/<name>/endpoint`: every server, as "<public ip>:51820"
#
# Macs use Home Manager, desk1 (Omarchy) uses wg-quick@wg0, nas1 (Synology)
# runs wireguard-go from /volume1/docker/wireguard, and phones use the WireGuard app.
{
  hub = "oracle2";
  port = 51820;

  nodes = {
    core1 = {
      site = "oci";
      ipv4 = "10.77.0.1";
      ipv6 = "fd77::1";
      publicKey = "bByeHZ/1A47Cw8V7y3zrrb8G5p+kbAT7cPh8RN1QMCE=";
      server = true;
    };
    oracle1 = {
      site = "oci";
      ipv4 = "10.77.0.11";
      ipv6 = "fd77::11";
      publicKey = "pt/qL8FDzuHSQWlEqOamXlOm3M+2aawbSiiT80IEJio=";
      server = true;
    };
    oracle2 = {
      site = "oci";
      ipv4 = "10.77.0.12";
      ipv6 = "fd77::12";
      publicKey = "94CFejro7FQvU3o6XtzmLT+338EgM8B0MM1npHQsw2o=";
      server = true;
    };
    oracle3 = {
      site = "oci";
      ipv4 = "10.77.0.13";
      ipv6 = "fd77::13";
      publicKey = "2VgaXN0SxnZCu4/M81vd84Ldl7hHdJ/c4D50PSCVOgM=";
      server = true;
    };
    nas1 = {
      site = "home";
      ipv4 = "10.77.0.21";
      ipv6 = "fd77::21";
      publicKey = "O7lmYUAXhVC+R02RuCp1MwzaQnvi7irIckTS/VFRwlc=";
    };
    mac1 = {
      ipv4 = "10.77.0.31";
      ipv6 = "fd77::31";
      publicKey = "X5jb9ecKpPwx5tPeDUNosuDxRVQ76o/9zJOFzL9H7hM=";
    };
    mac2 = {
      ipv4 = "10.77.0.32";
      ipv6 = "fd77::32";
      publicKey = "0RY3vuQZ+3Eq7AuSPGPC4etkvD5HAw/ErwwrFu8gxyg=";
    };
    desk1 = {
      site = "home";
      ipv4 = "10.77.0.41";
      ipv6 = "fd77::41";
      publicKey = "fxinqYjlK1HC7ylBOVATBL+6n543ZWQ6tV0/miPivVI=";
    };
    iphone1 = {
      ipv4 = "10.77.0.61";
      ipv6 = "fd77::61";
      publicKey = "yQYdidFzC2q//c3GOdIiw3sK2CFjKPBeppoTVGCLPDY=";
    };
    mini1 = {
      ipv4 = "10.77.0.71";
      ipv6 = "fd77::71";
      publicKey = "HUnpiD5mXpVtTMJQvvW6RCEuRBKddvk6/3IcI0b67go=";
    };
  };
}
