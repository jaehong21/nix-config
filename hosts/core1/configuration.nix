{ self, inputs, config, pkgs, ... }:

let
  k3sOverlay = final: prev: {
    k3s_1_35_2 =
      (import
        (pkgs.fetchFromGitHub {
          owner = "NixOS";
          repo = "nixpkgs";
          rev = "83e29f2b8791f6dec20804382fcd9a666d744c07";
          hash = "sha256-nex6TL2x1/sVHCyDWcvl1t/dbTedb9bAGC4DLf/pmYk=";
        })
        { system = pkgs.stdenv.hostPlatform.system; }).k3s;
  };
  dockerOverlay = final: prev: {
    docker_28_5_1 =
      (import
        (pkgs.fetchFromGitHub {
          owner = "NixOS";
          repo = "nixpkgs";
          rev = "de69d2ba6c70e747320df9c096523b623d3a4c35";
          hash = "sha256-2qsow3cQIgZB2g8Cy8cW+L9eXDHP6a1PsvOschk5y+E=";
        })
        { system = pkgs.stdenv.hostPlatform.system; }).docker;
  };
  caddyOverlay = final: prev: {
    caddy_2_10_0 =
      (import
        (pkgs.fetchFromGitHub {
          owner = "NixOS";
          repo = "nixpkgs";
          rev = "648f70160c03151bc2121d179291337ad6bc564b";
          hash = "sha256-FK8iq76wlacriq3u0kFCehsRYTAqjA9nfprpiSWRWIc=";
        })
        { system = pkgs.stdenv.hostPlatform.system; }).caddy;
  };
  headscaleOverlay = final: prev: {
    headscale_0_28_0 =
      (import
        (pkgs.fetchFromGitHub {
          owner = "NixOS";
          repo = "nixpkgs";
          rev = "09061f748ee21f68a089cd5d91ec1859cd93d0be";
          hash = "sha256-nyxxxW1/2ouu9dU0I02ul5pHrmUrE1JVFhfFlmYe3Lw=";
        })
        { system = pkgs.stdenv.hostPlatform.system; }).headscale;
  };
in
{
  nixpkgs.overlays = [
    k3sOverlay
    dockerOverlay
    caddyOverlay
    headscaleOverlay
  ];

  imports = [
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    ./disk-config.nix
    ./openclaw.nix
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

  networking.hostName = "core1";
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
      "cloudflare/api_token" = { };
      "restic/password" = { };
      "restic/r2/repository" = { };
      "restic/r2/env" = { };
      "postgres/core1/env" = { };
      "pocket_id/core1/env" = { };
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
        awscli2
        nh
        python313
        sqlite
      ];
    };
  };

  security.sudo.wheelNeedsPassword = false;
  services.getty.autologinUser = "jaehong21";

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

  services.caddy = {
    enable = true;
    environmentFile = "${config.sops.secrets."cloudflare/api_token".path}";
    package = pkgs.caddy_2_10_0.withPlugins {
      plugins = [ "github.com/caddy-dns/cloudflare@v0.2.2" ];
      hash = "sha256-GkmhBeHiuwdpRUDBPG9TRHqLvGnsxltPZMQ9CcRcdGA=";
    };
    # https://caddy.community/t/how-to-use-dns-provider-modules-in-caddy-2/8148
    globalConfig = ''
      acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}
    '';
    # https://github.com/NixOS/nixpkgs/blob/nixos-25.05/nixos/modules/services/web-servers/caddy/default.nix
    # cert is stored at `/var/lib/caddy/.local/share/caddy/certificates/acme-...`
    virtualHosts = {
      "headscale.jaehong21.com".extraConfig = ''
        reverse_proxy localhost:8080
      '';
      "id.jaehong21.com".extraConfig = ''
        reverse_proxy localhost:1411
      '';
      "hermes.jaehong21.com".extraConfig = ''
        reverse_proxy 127.0.0.1:9119
      '';
      # "uptime.jaehong21.com".extraConfig = ''
      #   reverse_proxy localhost:3001
      # '';
    };
  };

  services.headscale = {
    enable = true;
    package = pkgs.headscale_0_28_0;
    address = "0.0.0.0";
    port = 8080;
    # https://github.com/juanfont/headscale/blob/main/config-example.yaml
    settings = {
      server_url = "https://headscale.jaehong21.com";
      prefixes = {
        allocation = "random"; # default: "sequential"
      };
      dns = {
        magic_dns = true;
        base_domain = "ts.net"; # <hostname>.ts.net
        override_local_dns = true; # default
        # NOTE: dns.nameservers.global must be set when dns.override_local_dns is true
        nameservers.global = [
          "1.1.1.1"
          "1.0.0.1"
          "2606:4700:4700::1111"
          "2606:4700:4700::1001"
        ];
        extra_records = [
          {
            name = "nas.ts.net";
            type = "A";
            value = "192.168.0.9";
          }
        ];
      };
      database = {
        type = "sqlite"; # default
        # sqlite.path = "/var/lib/headscale/db.sqlite";
      };
    };
  };

  # Tailscale VPN
  services.tailscale = {
    enable = true;
  };

  jaehong21.wireguard.name = "core1";
  jaehong21.wireguard.trustInterface = true;

  services.rex = {
    enable = true;
    user = "jaehong21";
  };

  # docker
  virtualisation.docker.enable = true;
  virtualisation.docker.package = pkgs.docker_28_5_1;

  # Temporarily disable both agent services while retaining their data and setup.
  systemd.services.docker-openclaw.enable = false;
  systemd.services.docker-hermes.enable = false;

  # Hermes keeps its mutable configuration and runtime state outside Nix.
  # The official image runs Hermes as UID/GID 10000.
  systemd.tmpfiles.rules = [ "d /var/lib/hermes 0700 10000 10000 -" ];

  virtualisation.oci-containers = {
    backend = "docker";
    containers = {
      postgres = {
        image = "public.ecr.aws/docker/library/postgres:18.0";
        ports = [ "5432:5432" ];
        environment = {
          TZ = "Asia/Seoul";
          PGDATA = "/var/lib/postgresql/data";
          # POSTGRES_USER = "xxx";
          # POSTGRES_PASSWORD = "xxx";
          # POSTGRES_DB = "xxx";
        };
        environmentFiles = [ "${config.sops.secrets."postgres/core1/env".path}" ];
        volumes = [
          "/var/lib/postgresql/18:/var/lib/postgresql/data"
        ];
      };
      pocket-id = {
        image = "ghcr.io/pocket-id/pocket-id:v2.14.0";
        ports = [ "1411:1411" ];
        environment = {
          APP_URL = "https://id.jaehong21.com";
          TRUST_PROXY = "true";
          ANALYTICS_DISABLED = "true";
          # ENCRYPTION_KEY = "xxx";
          # default
          # PORT = "1411";
          # DB_CONNECTION_STRING = "data/pocket-id.db";
        };
        environmentFiles = [ "${config.sops.secrets."pocket_id/core1/env".path}" ];
        volumes = [
          "/var/lib/pocket-id:/app/data"
        ];
      };
      hermes = {
        image = "docker.io/nousresearch/hermes-agent:v0.23.0";
        autoStart = false;
        dependsOn = [ "pocket-id" ];
        cmd = [
          "gateway"
          "run"
        ];
        ports = [ "127.0.0.1:9119:9119" ];
        environment = {
          TZ = "Asia/Seoul";
          HERMES_DASHBOARD = "1";
          HERMES_DASHBOARD_HOST = "0.0.0.0";
          HERMES_DASHBOARD_OIDC_ISSUER = "https://id.jaehong21.com";
          HERMES_DASHBOARD_OIDC_CLIENT_ID = "hermes-dashboard";
          HERMES_DASHBOARD_OIDC_SCOPES = "openid profile email";
          HERMES_DASHBOARD_PUBLIC_URL = "https://hermes.jaehong21.com";
        };
        # Trust Caddy's Docker bridge address (172.17.0.1) through
        # dashboard.trusted_proxies in /var/lib/hermes/config.yaml.
        volumes = [
          "/var/lib/hermes:/opt/data"
        ];
        # Browser tools (Playwright/Chromium) need a larger shared-memory area.
        # extraOptions = [ "--shm-size=1g" ];
      };
    };
  };

  # k3s server
  services.k3s = {
    enable = true;
    package = pkgs.k3s_1_35_2;
    role = "server";
    tokenFile = "${config.sops.secrets."k3s/token".path}"; # only enable for etcd cluster
    nodeIP = "10.77.0.1"; # WireGuard IP (common/wireguard/nodes.nix)
    # NOTE: do not set serverAddr on the cluster-init node (would deadlock trying to join itself)
    # other server nodes (oracle1/2) must set serverAddr = "https://k3s.jaehong21.com:6443"
    clusterInit = true; # use etcd instead of sqlite
    extraFlags = [
      "--tls-san k3s.jaehong21.com"
      "--flannel-iface wg0"
      "--disable servicelb,traefik,local-storage,metrics-server"
    ];
  };

  # k3s advertises and runs flannel on wg0, so wait until wg0 has its address.
  systemd.services.k3s = {
    wants = [ "wireguard-wg0.service" ];
    after = [ "wireguard-wg0.service" ];
  };

  # restic backup
  services.restic = {
    backups = {
      # use `sudo restic-r2backup snapshots` to check
      r2backup = {
        initialize = true;
        passwordFile = config.sops.secrets."restic/password".path;

        # cloudflare R2
        repositoryFile = config.sops.secrets."restic/r2/repository".path;
        # 1) AWS_ACCESS_KEY_ID, 2) AWS_SECRET_ACCESS_KEY, 3) HC_URL should be set
        environmentFile = config.sops.secrets."restic/r2/env".path;
        extraOptions = [
          "s3.region=apac"
          "s3.bucket-lookup=path"
        ];
        paths = [
          "/var/lib/headscale"
          "/var/lib/caddy"
          "/var/lib/rancher/k3s/server/db"
          "/var/lib/pocket-id"
        ];
        timerConfig = {
          OnCalendar = "03:00"; # every day at 3am
          Persistent = true;
          RandomizedDelaySec = "10m"; # random delay up to 10 minutes
        };
        pruneOpts = [
          "--keep-daily=7"
          "--keep-monthly=12"
        ];
        # send ping to healthchecks.io
        backupCleanupCommand = "${pkgs.curl}/bin/curl -fsS -m 10 --retry 5 -o /dev/null $HC_URL";
      };
    };
  };

  # Open ports in the firewall.
  networking.firewall = {
    checkReversePath = "loose";
    trustedInterfaces = [ "tailscale0" ];
    # etcd (2379, 2380) is reached only over wg0, a trusted interface.
    allowedTCPPorts = [
      22 # ssh
      80 # http
      443 # https
      6443 # k3s api server
      10250 # kubelet metrics
    ];
    allowedUDPPorts = [
      config.services.tailscale.port # 41641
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
