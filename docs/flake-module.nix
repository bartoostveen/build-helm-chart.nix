{
  inputs,
  self,
  lib,
  ...
}:

let
  inherit (lib)
    concatMap
    hasPrefix
    optional
    removePrefix
    ;

  # Only options declared in this repository are documented, everything else must be filtered out
  root = "${self.outPath}/";
  rev = self.rev or null;

  transformOptions =
    opt:
    let
      declarations = concatMap (
        decl:
        let
          declPath = toString decl;
          subpath = removePrefix root declPath;
        in
        optional (hasPrefix root declPath) {
          name = subpath;
          url = "https://git.bartoostveen.nl/bart/build-helm-chart.nix/src/${
            if rev == null then "branch" else "commits"
          }/${if rev == null then "master" else rev}/${subpath}";
        }
      ) opt.declarations;
    in
    if opt.name == "perSystem" || declarations == [ ] then
      opt // { visible = false; }
    else
      opt // { inherit declarations; };
in
{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:

    let
      eval = inputs.flake-parts.lib.evalFlakeModule { inputs = { inherit self; }; } {
        imports = [ ../flake-module.nix ];
        systems = [ system ];
        perSystem._module.args.pkgs = pkgs;
      };

      optionsDoc = pkgs.nixosOptionsDoc {
        inherit (eval) options;
        documentType = "none";
        inherit transformOptions;
      };
    in
    {
      packages = {
        docs = pkgs.callPackage ./package.nix { inherit optionsDoc; };
        docs-serve = pkgs.writeShellApplication {
          name = "docs-serve";
          runtimeInputs = [
            pkgs.coreutils
            pkgs.mdbook
          ];
          text = ''
            cat ${./options-intro.md} ${optionsDoc.optionsCommonMark} > docs/src/options.md
            mdbook serve docs "$@"
          '';
        };
      };

      checks.docs = config.packages.docs;
    };
}
