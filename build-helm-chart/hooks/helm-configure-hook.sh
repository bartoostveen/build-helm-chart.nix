# shellcheck shell=bash

helmSetupEnv() {
  export HELM_CACHE_HOME="${HELM_CACHE_HOME:-$TMPDIR/helm/cache}"
  export HELM_CONFIG_HOME="${HELM_CONFIG_HOME:-$TMPDIR/helm/config}"
  export HELM_DATA_HOME="${HELM_DATA_HOME:-$TMPDIR/helm/data}"
}

helmConfigurePhase() {
  runHook preConfigure

  helmSetupEnv

  runHook postConfigure
}

if [ -z "${dontHelmConfigure-}" ] && [ -z "${configurePhase-}" ]; then
  configurePhase=helmConfigurePhase
fi
