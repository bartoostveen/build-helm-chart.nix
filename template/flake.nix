{
  description = "Helm charts";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    build-helm-chart = {
      url = "git+https://git.bartoostveen.nl/bart/build-helm-chart.nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:

    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
        "aarch64-linux"
      ];

      imports = [
        inputs.build-helm-chart.flakeModules.default
        inputs.build-helm-chart.flakeModules.treefmt
      ];

      perSystem =
        {
          system,
          ...
        }:

        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = [ inputs.build-helm-chart.overlays.default ];
          };

          helmCharts = {
            charts.my-chart = {
              path = ./my-chart;

              # Tags default to "<chart>-v<version>"; for a single chart you may prefer:
              # release.tagPrefix = "v";

              # Compare against the version packaged in nixpkgs as a sanity check:
              # appPackage = pkgs.my-app;

              # Add your own checks, e.g. a NixOS VM test:
              # extraChecks.e2e = pkgs.callPackage ./vm-test.nix { };
            };

            devShell = {
              enable = true;
              # Add new packages as you with
              extraPackages = [ ];
            };
          };
        };
    };
}
