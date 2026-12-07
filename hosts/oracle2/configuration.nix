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
        rev = "45ebaee5d90bab997812235564af4cf5107bde89";
        hash = "sha256-b8mTUdmB80tHcvvVD+Gf+X2HMMxHGiD/UmOr5nYDAmY=";
      }) { system = pkgs.stdenv.hostPlatform.system; }).k3s;
  };
  dockerOverlay = final: prev: {
    docker_28_5_1 =
      (import (pkgs.fetchFromGitHub {
        owner = "NixOS";
        repo = "nixpkgs";
        rev = "de69d2ba6c70e747320df9c096523b623d3a4c35";
        hash = "sha256-2qsow3cQIgZB2g8Cy8cW+L9eXDHP6a1PsvOschk5y+E=";
      }) { system = pkgs.stdenv.hostPlatform.system; }).docker;
  };
in
{
  nixpkgs.overlays = [
    k3sOverlay
    dockerOverlay
  ];

  imports = [
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    ./disk-config.nix
    inputs.sops-nix.nixosModules.sops
    inputs.rex.nixosModules.default
  ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
    };
    initrd.systemd.enable = true;
  };

  systemd.targets.multi-user.enable = true;

  networking.hostName = "oracle2";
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
    # NOTE: add `key.txt` manually
    age.keyFile = "/var/lib/sops-nix/key.txt";

    secrets = {
      "k3s/token" = { };
      "wireguard/oracle2/private_key" = { };
    };
  };

  users = {
    mutableUsers = false;
    users.jaehong21 = {
      isNormalUser = true;
      openssh.authorizedKeys.keys = [ (builtins.readFile ./id_rsa.pub) ];
      extraGroups = [
        "networkmanager"
        "wheel"
        "docker"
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

  # Tailscale VPN
  services.tailscale = {
    enable = true;
  };

  networking.wireguard.interfaces.wg0 = {
    ips = [
      "10.77.0.12/24"
      "fd77::12/64"
    ];
    listenPort = 51820;
    privateKeyFile = config.sops.secrets."wireguard/oracle2/private_key".path;
    peers = [
      {
        name = "mac1";
        publicKey = "X5jb9ecKpPwx5tPeDUNosuDxRVQ76o/9zJOFzL9H7hM=";
        allowedIPs = [
          "10.77.0.31/32"
          "fd77::31/128"
        ];
      }
      {
        name = "mac2";
        publicKey = "0RY3vuQZ+3Eq7AuSPGPC4etkvD5HAw/ErwwrFu8gxyg=";
        allowedIPs = [
          "10.77.0.32/32"
          "fd77::32/128"
        ];
      }
    ];
  };
  boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
  boot.kernel.sysctl."net.ipv6.conf.all.forwarding" = 1;

  services.rex = {
    enable = true;
    user = "jaehong21";
  };

  # docker
  virtualisation.docker.enable = true;
  virtualisation.docker.package = pkgs.docker_28_5_1;
  virtualisation.oci-containers = {
    backend = "docker";
    containers = { };
  };

  # haproxy
  services.haproxy = {
    enable = true;
    config = builtins.readFile ./haproxy.cfg;
  };

  # MagicDNS can become available after tailscaled has started.
  systemd.services.haproxy = {
    wants = [
      "network-online.target"
      "tailscaled.service"
    ];
    after = [
      "network-online.target"
      "tailscaled.service"
    ];
    serviceConfig.RestartSec = "5s";
  };

  # k3s server (joins core1's embedded etcd cluster)
  services.k3s = {
    enable = true;
    role = "server";
    tokenFile = "${config.sops.secrets."k3s/token".path}";
    serverAddr = "https://k3s.jaehong21.com:6443";
    clusterInit = false; # join existing etcd cluster
    extraFlags = [
      "--tls-san k3s.jaehong21.com"
      "--flannel-iface tailscale0"
      "--disable servicelb,traefik,local-storage,metrics-server"
    ];
  };

  # Open ports in the firewall.
  networking.firewall = {
    checkReversePath = "loose";
    trustedInterfaces = [ "tailscale0" ];
    allowedTCPPorts = [
      22 # ssh
      80 # http
      443 # https
      2379 # etcd client
      2380 # etcd peer
      6443 # k3s api server
      10250 # kubelet metrics
    ];
    allowedUDPPorts = [
      config.services.tailscale.port # 41641
      8472 # flannel (vxlan)
      config.networking.wireguard.interfaces.wg0.listenPort # 51820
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
