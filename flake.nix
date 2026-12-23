{
  description = "jaehong21 system flake";

  inputs = {
    # Nix Ecosystem
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Home Manager
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    # disko
    disko = {
      # "${builtins.fetchTarball "https://github.com/nix-community/disko/archive/v1.11.0.tar.gz"}/module.nix"
      url = "https://github.com/nix-community/disko/archive/v1.11.0.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Secrets
    sops-nix.url = "github:Mic92/sops-nix";

    # https://www.superlogical.com/rex/docs/linux/installation#nix-and-nixos
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-stable,
      home-manager,
      ...
    }@inputs:
    {
      homeConfigurations = {
        "jaehong21@desk1" = self.homeConfigurations.desk1;
        desk1 = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs-stable { system = "x86_64-linux"; };
          extraSpecialArgs = {
            inherit self inputs;
            nixConfigDir = "/home/jaehong21/.config/nix-config";
          };
          modules = [ ./home/desk1/configuration.nix ];
        };

        # Prefer the remote profile over the username-only fallback on mini1.
        "jaehong21@mini1" = self.homeConfigurations.mini1;
        "jaehong21@mini1.local" = self.homeConfigurations.mini1;
        mini1 = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs { system = "aarch64-darwin"; };
          extraSpecialArgs = {
            inherit self inputs;
            nixConfigDir = "/Users/jaehong21/.config/nix-config";
          };
          modules = [ ./home/mini1/configuration.nix ];
        };

        "jetty" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "aarch64-darwin";
            config.allowUnfree = true;
          };
          extraSpecialArgs = {
            inherit self inputs;
            nixConfigDir = "/Users/jetty/.config/nix-config";
          };
          modules = [
            ./home/jetty/configuration.nix
          ];
        };

        "jaehong21" = home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            system = "aarch64-darwin";
            config.allowUnfree = true;
          };
          extraSpecialArgs = {
            inherit self inputs;
            nixConfigDir = "/Users/jaehong21/.config/nix-config";
          };
          modules = [
            ./home/jaehong21/configuration.nix
          ];
        };
      };

      # Build nixos flake using:
      # $ sudo nixos-rebuild build --flake .#berry2
      nixosConfigurations = {
        core1 = nixpkgs-stable.lib.nixosSystem {
          system = "aarch64-linux";
          pkgs = import nixpkgs-stable {
            system = "aarch64-linux";
            config.allowUnfree = true;
          };
          specialArgs = { inherit self inputs; };
          modules = [
            ./hosts/core1/configuration.nix
          ];
        };
        oracle1 = nixpkgs-stable.lib.nixosSystem {
          system = "aarch64-linux";
          pkgs = import nixpkgs-stable {
            system = "aarch64-linux";
            config.allowUnfree = true;
          };
          specialArgs = { inherit self inputs; };
          modules = [
            ./hosts/oracle1/configuration.nix
          ];
        };
        oracle2 = nixpkgs-stable.lib.nixosSystem {
          system = "aarch64-linux";
          pkgs = import nixpkgs-stable {
            system = "aarch64-linux";
            config.allowUnfree = true;
          };
          specialArgs = { inherit self inputs; };
          modules = [
            ./hosts/oracle2/configuration.nix
          ];
        };
        oracle3 = nixpkgs-stable.lib.nixosSystem {
          system = "aarch64-linux";
          pkgs = import nixpkgs-stable {
            system = "aarch64-linux";
            config.allowUnfree = true;
          };
          specialArgs = { inherit self inputs; };
          modules = [
            ./hosts/oracle3/configuration.nix
          ];
        };
      };
    };
}
