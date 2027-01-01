{
  self,
  inputs,
  config,
  pkgs,
  ...
}:

let
  k3sOverlay = final: prev: {
    k3s =
      (import (pkgs.fetchFromGitHub {
        owner = "NixOS";
        repo = "nixpkgs";
        rev = "a349d4b3ce421fa2a68b233bf13609665ebf0884";
        hash = "sha256-CiN1yJeCXmymj87irCF6TEvUCqZU7dRwN0C91bQ5t/Y=";
      }) { system = pkgs.stdenv.hostPlatform.system; }).k3s_1_36;
  };
in
{
  nixpkgs.overlays = [
    k3sOverlay
  ];

  imports = [
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    ./disk-config.nix
    inputs.sops-nix.nixosModules.sops
    inputs.rex.nixosModules.default
    ../../modules/hosts/wireguard.nix
  ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
    };
  };

  systemd.targets.multi-user.enable = true;

  networking.hostName = "oracle3";
  networking.networkmanager.enable = true;

  time.timeZone = "Asia/Seoul";
  i18n.defaultLocale = "en_US.UTF-8";

  # sops-nix for secrets
  # for NixOS, it used to store at `/run/secrets`
  sops = {
    # self.outPath is the flake absolute path
    defaultSopsFile = "${self.outPath}/secrets/encrypted.yaml";
    defaultSopsFormat = "yaml";
    # should have no passphrase
    # NOTE: add `key-pq.txt` manually (age-keygen -pq)
    age.keyFile = "/var/lib/sops-nix/key-pq.txt";

    secrets = {
      "k3s/token" = { };
    };
  };

  users = {
    mutableUsers = false;
    users.jaehong21 = {
      isNormalUser = true;
      openssh.authorizedKeys.keys = [
        (builtins.readFile ../../common/ssh/mac1.pub)
        (builtins.readFile ../../common/ssh/mini1.pub)
        (builtins.readFile ../../common/ssh/desk1.pub)
      ];
      extraGroups = [
        "networkmanager"
        "wheel"
      ];

      packages = with pkgs; [
        nh
        python313
      ];
    };
  };

  security.sudo.wheelNeedsPassword = false;
  services.getty.autologinUser = null;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  environment.systemPackages = with pkgs; [
    curl
    dnsutils
    git
    htop
    nfs-utils
    vim
    wget
  ];

  # Enable vnstat
  services.vnstat.enable = true;

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
    };
  };

  jaehong21.wireguard.name = "oracle3";
  jaehong21.wireguard.trustInterface = true;

  services.rex = {
    enable = true;
    user = "jaehong21";
  };

  # haproxy
  services.haproxy = {
    enable = true;
    config = builtins.readFile ./haproxy.cfg;
  };

  # Backup servers are WireGuard IPs, so haproxy starts without DNS; health checks
  # mark them up once wg0 is connected.
  systemd.services.haproxy = {
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    serviceConfig.RestartSec = "5s";
  };

  # k3s agent
  services.k3s = {
    enable = true;
    role = "agent";
    tokenFile = "${config.sops.secrets."k3s/token".path}";
    nodeIP = "10.77.0.13"; # WireGuard IP (common/wireguard/nodes.nix)
    serverAddr = "https://k3s.jaehong21.com:6443";
    extraFlags = [
      "--flannel-iface wg0"
    ];
  };

  # k3s advertises and runs flannel on wg0, so wait until wg0 has its address.
  systemd.services.k3s = {
    wants = [ "wireguard-wg0.service" ];
    after = [ "wireguard-wg0.service" ];
  };

  # Open ports in the firewall.
  networking.firewall = {
    checkReversePath = "loose";
    allowedTCPPorts = [
      22 # ssh
      80 # http
      443 # https
      10250 # kubelet metrics
    ];
    allowedUDPPorts = [
      8472 # flannel (vxlan)
    ];
  };
  # networking.firewall.enable = false;

  # Disable documentation for minimal install.
  documentation.enable = false;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.11"; # Did you read the comment?
}
