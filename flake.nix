{
  description = "Configuration for nix os systems";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixpkgs-headscale.url = "github:nixos/nixpkgs/a349d4b3ce421fa2a68b233bf13609665ebf0884";
    nixpkgs-authentik.url = "github:nixos/nixpkgs/3aadb7ca9eac2891d52a9dec199d9580a6e2bf44";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    authentik-nix = {
      url = "github:nix-community/authentik-nix";
      inputs.nixpkgs.follows = "nixpkgs-authentik";
    };
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mysecrets = {
      url = "git+ssh://git@github.com/JonaWe/nix-secrets.git?shallow=1";
      flake = false;
    };
    photon-to-memory.url = "git+ssh://git@github.com/JonaWe/PhotonToMemory.git";
    nix-minecraft.url = "github:Infinidoge/nix-minecraft";
  };
  outputs = inputs @ {
    self,
    nixpkgs,
    nixpkgs-unstable,
    home-manager,
    ...
  }: let
    username = "jona";
    specialArgs = {
      pkgs-unstable = import nixpkgs-unstable {
        system = "x86_64-linux";
        config.allowUnfree = true;
      };
      inherit username inputs;
    };
  in {
    nixosConfigurations = {
      ant = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        system = "x86_64-linux";

        modules = [
          ./hosts/ant
          ./users/jona/nixos.nix
          ./modules

          inputs.disko.nixosModules.disko
          home-manager.nixosModules.home-manager
          inputs.authentik-nix.nixosModules.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = specialArgs;
            home-manager.backupFileExtension = ".hm.bak";
            home-manager.users.${username} = import ./users/${username}/base-home.nix;
          }
        ];
      };
      albatross = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        system = "x86_64-linux";

        modules = [
          ./hosts/albatross
          ./users/jona/nixos.nix
          ./modules

          inputs.disko.nixosModules.disko
          home-manager.nixosModules.home-manager
          inputs.authentik-nix.nixosModules.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = specialArgs;
            home-manager.backupFileExtension = ".hm.bak";
            home-manager.users.${username} = import ./users/${username}/base-home.nix;
          }
        ];
      };
      octopus = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        system = "x86_64-linux";

        modules = [
          ./hosts/octopus
          ./users/jona/nixos.nix
          ./modules

          inputs.disko.nixosModules.disko
          home-manager.nixosModules.home-manager
          inputs.authentik-nix.nixosModules.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = specialArgs;
            home-manager.backupFileExtension = ".hm.bak";
            home-manager.users.${username} = import ./users/${username}/sway-home.nix;
          }
        ];
      };
      pangolin = nixpkgs.lib.nixosSystem {
        inherit specialArgs;
        system = "x86_64-linux";
        modules = [
          ./hosts/pangolin
          ./users/jona/nixos.nix
          ./modules

          inputs.disko.nixosModules.disko
          home-manager.nixosModules.home-manager
          inputs.authentik-nix.nixosModules.default
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = specialArgs;
            home-manager.backupFileExtension = ".hm.bak";
            home-manager.users.${username} = import ./users/${username}/sway-home.nix;
          }
        ];
      };
    };
  };
}
