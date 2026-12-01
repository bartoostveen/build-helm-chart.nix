# shellcheck shell=bash

helmBuildPhase() {
  runHook preBuild

  local -a chartDirs=() flagsArray=()
  concatTo chartDirs helmChartDirs
  if ((${#chartDirs[@]} == 0)); then chartDirs=(.); fi
  concatTo flagsArray helmPackageFlags helmPackageFlagsArray

  if [[ -n ${helmChartVersion-} ]]; then
    flagsArray+=(--version "$helmChartVersion")
  fi
  if [[ -n ${helmAppVersion-} ]]; then
    flagsArray+=(--app-version "$helmAppVersion")
  fi

  local dest="${helmPackageDir:-dist}"
  mkdir -p "$dest"

  local dir
  for dir in "${chartDirs[@]}"; do
    echo "running: helm package ${flagsArray[*]} --destination $dest $dir"
    helm package "${flagsArray[@]}" --destination "$dest" "$dir"
  done

  runHook postBuild
}

if [ -z "${dontHelmBuild-}" ] && [ -z "${buildPhase-}" ]; then
  buildPhase=helmBuildPhase
fi
