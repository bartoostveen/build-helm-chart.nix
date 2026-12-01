{
  lib,
  stdenv,
  kubernetes-helm,
  helmConfigureHook,
  helmCheckHook,
  helmBuildHook,
  helmInstallHook,
}:

lib.extendMkDerivation {
  constructDrv = stdenv.mkDerivation;

  excludeDrvArgNames = [
    "chartDir"
    "chartDirs"
    "chartVersion"
    "appVersion"
    "singleFile"
  ];

  extendDrvArgs =
    finalAttrs:
    {
      chartDir ? null,
      chartDirs ? [ "." ],
      chartVersion ? null,
      appVersion ? null,
      singleFile ? false,
      ...
    }@args:

    {
      __structuredAttrs = args.__structuredAttrs or true;
      strictDeps = args.strictDeps or true;

      name = args.name or "${finalAttrs.pname}-${finalAttrs.version}.tar.gz";

      nativeBuildInputs = (args.nativeBuildInputs or [ ]) ++ [
        helmConfigureHook
        helmCheckHook
        helmBuildHook
        helmInstallHook
      ];

      doCheck = args.doCheck or true;

      helmChartDirs = if chartDir != null then [ chartDir ] else chartDirs;
      helmLintFlags = args.helmLintFlags or [ "--strict" ];

      passthru = {
        inherit appVersion;
      }
      // (args.passthru or { });

      meta = {
        inherit (kubernetes-helm.meta) platforms;
      }
      // args.meta or { };
    }
    // lib.optionalAttrs (chartVersion != null) { helmChartVersion = chartVersion; }
    // lib.optionalAttrs (appVersion != null) { helmAppVersion = appVersion; }
    // lib.optionalAttrs singleFile { helmInstallSingleFile = true; };
}
