# shellcheck shell=bash

helmCheckPhase() {
  runHook preCheck

  local -a chartDirs=() flagsArray=()
  concatTo chartDirs helmChartDirs
  if ((${#chartDirs[@]} == 0)); then chartDirs=(.); fi
  concatTo flagsArray helmLintFlags helmLintFlagsArray

  local dir
  for dir in "${chartDirs[@]}"; do
    echo "running: helm lint ${flagsArray[*]} $dir"
    helm lint "${flagsArray[@]}" "$dir"
  done

  runHook postCheck
}

if [ -z "${dontHelmCheck-}" ] && [ -z "${checkPhase-}" ]; then
  checkPhase=helmCheckPhase
fi
