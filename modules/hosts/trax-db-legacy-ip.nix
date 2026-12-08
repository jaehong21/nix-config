# TEMPORARY: trax-api's DATABASE_URL (age-encrypted in the trax-be image's fnox.toml) still
# points at core1's old Tailscale IP. Redirect it to core1's postgres over WireGuard until
# that URL uses 10.77.0.1 (or fd77::1), then remove this module from every host.
{ ... }:

let
  rule = "PREROUTING -d 100.73.30.68/32 -p tcp --dport 5432 -j DNAT --to-destination 10.77.0.1:5432";
in
{
  networking.firewall.extraCommands = ''
    iptables -t nat -C ${rule} 2>/dev/null || iptables -t nat -I ${rule}
  '';
  networking.firewall.extraStopCommands = ''
    iptables -t nat -D ${rule} 2>/dev/null || true
  '';
}
