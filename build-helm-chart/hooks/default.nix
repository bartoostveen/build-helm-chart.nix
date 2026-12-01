{
  makeSetupHook,
  kubernetes-helm,
}:

let
  mkHook =
    name: script: description:
    makeSetupHook {
      inherit name;
      propagatedBuildInputs = [ kubernetes-helm ];
      meta = {
        inherit description;
        inherit (kubernetes-helm.meta) platforms;
      };
    } script;
in
{
  helmConfigureHook =
    mkHook "helm-configure-hook" ./helm-configure-hook.sh
      "Sets up Helm in configurePhase";
  helmCheckHook = mkHook "helm-check-hook" ./helm-check-hook.sh "Lints Helm charts in checkPhase";
  helmBuildHook = mkHook "helm-build-hook" ./helm-build-hook.sh "Packages Helm charts in buildPhase";
  helmInstallHook =
    mkHook "helm-install-hook" ./helm-install-hook.sh
      "Installs packaged Helm charts in installPhase";
}
