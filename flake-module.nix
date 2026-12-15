{
  lib,
  flake-parts-lib,
  ...
}:

let
  inherit (lib)
    # keep-sorted start
    attrNames
    concatMapAttrs
    escapeShellArg
    escapeShellArgs
    filterAttrs
    getExe
    head
    length
    literalExpression
    literalMD
    mapAttrs
    mapAttrs'
    mapAttrsToList
    mkDefault
    mkEnableOption
    mkIf
    mkOption
    nameValuePair
    optionalAttrs
    trim
    types
    unique
    warn
    # keep-sorted end
    ;

  inherit (types)
    # keep-sorted start
    attrsOf
    bool
    listOf
    nullOr
    package
    path
    str
    submodule
    # keep-sorted end
    ;

  # Reads a field in <chart>/Chart.yaml
  readChartField =
    pkgs: path: field:
    trim (
      builtins.readFile (
        pkgs.runCommand "helm-chart-${field}" { } ''
          ${getExe pkgs.yq} -r '.${field}' ${path}/Chart.yaml > $out
        ''
      )
    );

  releaseScripts =
    pkgs: name: chart:

    let
      inherit (chart.release)
        directory
        changelog
        tagPrefix
        towncrier
        ;
      attr = escapeShellArg ".#${name}.version";

      towncrierBuild = pkgs.writeShellApplication {
        name = "towncrier-build-${name}";
        runtimeInputs = [ towncrier ];
        text = ''
          version=$(nix eval --raw ${attr})
          towncrier build --dir ${escapeShellArg directory} \
            --version "$version" --yes --date "$(date +%Y-%m-%d)" "$@"
        '';
      };

      getChangelog = pkgs.writeShellApplication {
        name = "get-changelog-${name}";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.git
        ];
        text = ''
          git diff HEAD~ HEAD -- ${escapeShellArg changelog} | grep '^[+]' | sed 's/^+//' | tail -n +3
        '';
      };

      tag = pkgs.writeShellApplication {
        name = "tag-release-${name}";
        runtimeInputs = [ pkgs.git ];
        text = ''
          ${getExe towncrierBuild}
          version=$(nix eval --raw ${attr})
          git add .
          git commit -m "chore: Release ${name} $version"
          git tag ${escapeShellArg tagPrefix}"$version" -m "Release ${name} $version" "$@"
          git show
        '';
      };
    in
    {
      "towncrier-build-${name}" = towncrierBuild;
      "get-changelog-${name}" = getChangelog;
      "tag-release-${name}" = tag;
    };

  checkSucceeded = pkgs: pkgs.runCommand "ok" { } "touch $out";

  versionCheck =
    pkgs: name: chart:

    let
      compared = builtins.compareVersions chart.appPackage.version chart.appVersion;
    in
    if compared == 1 then
      throw "${name}: version of ${chart.appPackage.name} (${chart.appPackage.version}) is newer than appVersion (${chart.appVersion})!"
    else if compared == -1 then
      warn "${name}: version of ${chart.appPackage.name} (${chart.appPackage.version}) is older than appVersion (${chart.appVersion})" (
        checkSucceeded pkgs
      )
    else
      (checkSucceeded pkgs);

  renderCheck =
    pkgs: name: chart:
    pkgs.runCommand "${name}-rendered" { nativeBuildInputs = [ pkgs.kubernetes-helm ]; } ''
      export HOME="$TMPDIR"
      helm install --dry-run=client --debug ${escapeShellArgs chart.render.extraArgs} \
        test-release ${chart.path} > $out
    '';
in
{
  options.perSystem = flake-parts-lib.mkPerSystemOption (
    { config, pkgs, ... }:

    let
      cfg = config.helmCharts;
    in
    {
      options.helmCharts = {
        charts = mkOption {
          type = attrsOf (
            submodule (
              {
                name,
                config,
                ...
              }:

              {
                options = {
                  path = mkOption {
                    type = path;
                    example = literalExpression "./charts/my-chart";
                    description = "Directory containing `Chart.yaml`.";
                  };

                  version = mkOption {
                    type = str;
                    default = readChartField pkgs config.path "version";
                    defaultText = literalMD "`version` from `Chart.yaml`";
                    description = "Chart version.";
                  };

                  appVersion = mkOption {
                    type = str;
                    default = readChartField pkgs config.path "appVersion";
                    defaultText = literalMD "`appVersion` from `Chart.yaml`";
                    description = "Application version.";
                  };

                  package = mkOption {
                    type = package;
                    default = pkgs.buildHelmChart {
                      pname = name;
                      src = config.path;
                      inherit (config) version appVersion;
                      chartVersion = config.version;
                      kubernetes-helm = cfg.helmPackage;
                    };
                    defaultText = literalMD "runs `helm package`";
                    description = "The built chart package";
                  };

                  appPackage = mkOption {
                    type = nullOr package;
                    default = null;
                    example = literalExpression "pkgs.git-pages";
                    description = ''
                      Package providing the application, e.g. from nixpkgs. When set, a
                      `<name>-version` check fails if its version is newer than
                      `appVersion` and warns if it is older.
                    '';
                  };

                  render = {
                    enable = mkOption {
                      type = bool;
                      default = true;
                      description = "Add a check that renders the chart with `helm install --dry-run=client`.";
                    };
                    extraArgs = mkOption {
                      type = listOf str;
                      default = [ ];
                      example = [
                        "--values"
                        "ci/values.yaml"
                      ];
                      description = "Extra arguments for the render check's `helm install`.";
                    };
                  };

                  extraChecks = mkOption {
                    type = attrsOf package;
                    default = { };
                    example = literalExpression "{ e2e = pkgs.callPackage ./vm-test.nix { }; }";
                    description = "Extra checks, exposed as `checks.<name>-<attr>`.";
                  };

                  release = {
                    enable = mkOption {
                      type = bool;
                      default = true;
                      description = "Generate towncrier/changelog/tag helper scripts for this chart.";
                    };
                    directory = mkOption {
                      type = str;
                      default = ".";
                      example = "charts/my-chart";
                      description = "Repo-relative directory holding towncrier config and news fragments.";
                    };
                    changelog = mkOption {
                      type = str;
                      default = "${config.release.directory}/CHANGELOG.md";
                      defaultText = literalExpression ''"''${release.directory}/CHANGELOG.md"'';
                      description = "Repo-relative path of the changelog file.";
                    };
                    tagPrefix = mkOption {
                      type = str;
                      default = "${name}-v";
                      defaultText = literalExpression ''"''${name}-v"'';
                      example = "v";
                      description = "Prefix for git tags created by the tag-release script.";
                    };
                    towncrier = mkOption {
                      type = package;
                      default = pkgs.python3Packages.towncrier;
                      defaultText = literalExpression "pkgs.python3Packages.towncrier";
                      description = "towncrier package.";
                    };
                  };
                };
              }
            )
          );
          default = { };
          description = "Helm charts to package, keyed by name.";
        };

        defaultChart = mkOption {
          type = nullOr str;
          default = null;
          description = ''
            Chart exposed as `packages.default`. If null and exactly one chart
            is defined, that chart is used.
          '';
        };

        helmPackage = mkOption {
          type = package;
          readOnly = true;
          default =
            if cfg.helmPlugins == [ ] then
              pkgs.kubernetes-helm
            else
              pkgs.kubernetes-helm-wrapped.override { plugins = cfg.helmPlugins; };
          defaultText = literalMD "`pkgs.kubernetes-helm`, wrapped with `helmPlugins` when set";
          description = "The Helm package used";
        };

        helmPlugins = mkOption {
          type = listOf package;
          default = [ ];
          description = "List of Helm Plugins";
        };

        devShell = {
          enable = mkEnableOption "the default devshell for helm charts";
          extraPackages = mkOption {
            type = listOf package;
            default = [ ];
            description = "Extra packages for the dev shell.";
          };
        };
      };
    }
  );

  config.perSystem =
    {
      config,
      pkgs,
      ...
    }:

    let
      cfg = config.helmCharts;
      names = attrNames cfg.charts;

      releaseCharts = filterAttrs (_: c: c.release.enable) cfg.charts;
      releasePackages = concatMapAttrs (releaseScripts pkgs) releaseCharts;

      defaultName =
        if cfg.defaultChart != null then
          cfg.defaultChart
        else if length names == 1 then
          head names
        else
          null;

      shell = pkgs.mkShell {
        packages = [
          pkgs.kubectl
          pkgs.kustomize
          cfg.helmPackage
        ]
        ++ unique (mapAttrsToList (_: chart: chart.release.towncrier) releaseCharts)
        ++ mapAttrsToList (name: _: releasePackages."tag-release-${name}") releaseCharts
        ++ cfg.devShell.extraPackages;
      };
    in
    {
      packages =
        mapAttrs (_: c: c.package) cfg.charts
        // releasePackages
        // optionalAttrs (defaultName != null) { default = cfg.charts.${defaultName}.package; };

      checks = concatMapAttrs (
        name: chart:
        {
          ${name} = chart.package;
        }
        // optionalAttrs chart.render.enable {
          "${name}-render" = renderCheck pkgs name chart;
        }
        // optionalAttrs (chart.appPackage != null) {
          "${name}-version" = versionCheck pkgs name chart;
        }
        // mapAttrs' (k: v: nameValuePair "${name}-${k}" v) chart.extraChecks
      ) cfg.charts;

      devShells = mkIf cfg.devShell.enable {
        helm-charts = shell;
        default = mkDefault shell;
      };
    };
}
