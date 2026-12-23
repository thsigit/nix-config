# flake.nix

{
  description = "Homelab NixOS flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    catppuccin = {
      url = "github:catppuccin/nix";
    };

    litellm-cli = {
      url = "path:/srv/repo/litellm-cli";
      flake = false;
    };

    opencode = {
      url = "github:anomalyco/opencode/v1.19.5";
    };

    google-drive-video-helper = {
      url = "path:/srv/repo/google-drive-video-helper";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, sops-nix, home-manager, catppuccin, opencode, ... }:

    let
      system = "x86_64-linux";

      commonSpecialArgs = {
        litellmCli = self.inputs.litellm-cli;
        inherit home-manager catppuccin opencode;
        googleDriveVideoHelper = self.inputs.google-drive-video-helper;
      };

      mkSystem = machine: profile:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = commonSpecialArgs;

          modules = [
            {
              nixpkgs.config = {
                permittedInsecurePackages = [
                  "pnpm-9.15.9"
                ];
            
                allowUnfreePredicate = pkg:
                  builtins.elem (nixpkgs.lib.getName pkg) [
                    "open-webui"
                  ];
              };
            }

            sops-nix.nixosModules.sops
            catppuccin.nixosModules.catppuccin
            (./machines + "/${machine}")
            (./profiles + "/${profile}")
          ];
        };

    in {

    nixosConfigurations = {
      server =
        mkSystem "portege-r30c" "server";

      workstation =
        mkSystem "portege-r30c" "workstation";

      failsafe =
        mkSystem "portege-r30c" "failsafe";

      system =
        mkSystem "portege-r30c" "system";

      ai-gateway =
        mkSystem "portege-r30c" "ai-gateway";
    };
  };
}
