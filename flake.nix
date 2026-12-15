{
  description = "flake-parts modules for packaging, checking and releasing Helm charts";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ self, flake-parts, ... }:

    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
        "aarch64-linux"
      ];

      imports = [
        flake-parts.flakeModules.flakeModules

        ./treefmt-module.nix
        ./docs/flake-module.nix
      ];

      flake = {
        flakeModules = {
          default = ./flake-module.nix;
          treefmt = ./treefmt-module.nix;
        };
        overlays.default =
          final: _prev:
          let
            hooks = final.callPackage ./build-helm-chart/hooks { };
          in
          {
            inherit (hooks)
              helmConfigureHook
              helmCheckHook
              helmBuildHook
              helmInstallHook
              ;
            buildHelmChart = final.callPackage ./build-helm-chart { };
          };
        templates.default = {
          path = ./template;
          description = "Helm chart repository: lint, package, check and release charts with Nix";
          welcomeText = ''
            # Helm chart repository

            1. `git init && git add . && nix flake lock`
            2. `nix develop`
            3. `helm create <my-chart>`

            See README.md for building, checking and releasing.
          '';
        };
      };

      perSystem =
        {
          pkgs,
          system,
          ...
        }:

        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ self.overlays.default ];
          };

          devShells.default = pkgs.mkShell {
            packages = [
              pkgs.kubectl
              pkgs.kustomize
              pkgs.kubernetes-helm
              pkgs.mdbook
            ];
          };
        };
    };
}
