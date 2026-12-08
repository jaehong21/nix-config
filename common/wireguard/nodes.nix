# WireGuard mesh nodes (public information only).
#
# - Servers (`server = true`) connect to each other directly (full mesh).
# - Other nodes (Macs) are spokes that only peer with `hub`.
#
# Secrets in sops:
# - `wireguard/<name>/private_key`: every node
# - `wireguard/<name>/endpoint`: every server, as "<public ip>:51820"
{
  hub = "oracle2";
  port = 51820;

  nodes = {
    core1 = {
      ipv4 = "10.77.0.1";
      ipv6 = "fd77::1";
      publicKey = "bByeHZ/1A47Cw8V7y3zrrb8G5p+kbAT7cPh8RN1QMCE=";
      server = true;
    };
    oracle1 = {
      ipv4 = "10.77.0.11";
      ipv6 = "fd77::11";
      publicKey = "pt/qL8FDzuHSQWlEqOamXlOm3M+2aawbSiiT80IEJio=";
      server = true;
    };
    oracle2 = {
      ipv4 = "10.77.0.12";
      ipv6 = "fd77::12";
      publicKey = "94CFejro7FQvU3o6XtzmLT+338EgM8B0MM1npHQsw2o=";
      server = true;
    };
    oracle3 = {
      ipv4 = "10.77.0.13";
      ipv6 = "fd77::13";
      publicKey = "2VgaXN0SxnZCu4/M81vd84Ldl7hHdJ/c4D50PSCVOgM=";
      server = true;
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
  };
}
