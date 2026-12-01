# shellcheck shell=bash

helmInstallPhase() {
  runHook preInstall

  local src="${helmPackageDir:-dist}"
  local -a packages=()
  local f
  for f in "$src"/*.tgz; do
    [[ -e $f ]] && packages+=("$f")
  done

  if ((${#packages[@]} == 0)); then
    echo "helmInstallHook: no .tgz files found in '$src'; did the build phase run?" >&2
    exit 1
  fi

  if [[ -n ${helmInstallSingleFile-} ]]; then
    if ((${#packages[@]} != 1)); then
      echo "helmInstallHook: helmInstallSingleFile requires exactly one package, found ${#packages[@]}" >&2
      exit 1
    fi
    # shellcheck disable=SC2154
    install -Dm444 "${packages[0]}" "$out"
  else
    # shellcheck disable=SC2154
    install -Dm444 -t "$out" "${packages[@]}"
  fi

  runHook postInstall
}

if [ -z "${dontHelmInstall-}" ] && [ -z "${installPhase-}" ]; then
  installPhase=helmInstallPhase
fi
