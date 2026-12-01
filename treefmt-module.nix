{
  inputs,
  ...
}:

{
  imports = [ inputs.treefmt-nix.flakeModule ];

  perSystem =
    {
      pkgs,
      lib,
      ...
    }:

    let
      inherit (lib) mkDefault;
    in
    {
      treefmt = {
        programs.nixfmt.enable = mkDefault true;
        programs.statix.enable = mkDefault true;
        programs.deadnix.enable = mkDefault true;
        programs.shellcheck.enable = mkDefault true;
        programs.keep-sorted.enable = mkDefault true;
        programs.prettier = {
          enable = mkDefault true;
          excludes = [
            "*.yaml"
            "CHANGELOG.md"
          ];
        };
        programs.yamlfmt = {
          enable = mkDefault true;
          includes = [ "**/*/values.yaml" ];
        };
        settings.formatter.markdownlint = {
          command = pkgs.markdownlint-cli2;
          options = [ "--fix" ];
          includes = [ "*.md" ];
          excludes = [
            "CHANGELOG.md"
            "changelog.d/**"
          ];
        };
      };
    };
}
