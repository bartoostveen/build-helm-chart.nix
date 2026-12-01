# Helm charts

Helm chart repository built with
[build-helm-chart.nix](https://git.bartoostveen.nl/bart/build-helm-chart.nix).
Every chart is linted, packaged, render-checked and released through Nix.

## Layout

```text
.
├── flake.nix          # registers charts under `helmCharts.charts`
├── changelog.d/       # towncrier news fragments
├── CHANGELOG.md
└── towncrier.toml
```

## Getting started

Flakes only see files tracked by git, so:

```sh
git init && git add . && nix flake lock
nix develop        # or `ln -s .envrc.recommended .envrc && direnv allow`
```

To turn the example chart into your own, rename the `my-chart` directory, set
`name` in its `Chart.yaml`, and rename `charts.my-chart` in `flake.nix` to
match.

## Commands

| Command                | Description                                              |
| ---------------------- | -------------------------------------------------------- |
| `nix build .#my-chart` | Lint and package the chart (`result/*.tgz`)              |
| `nix flake check`      | Build every chart and run every check                    |
| `nix fmt`              | Format the repository (nix, shell, markdown, values)     |
| `nix develop`          | Shell with `helm`, `kubectl`, `kustomize`, release tools |

`nix flake check` runs, per chart:

- `<chart>`: the lint + package build
- `<chart>-render`: `helm install --dry-run=client` of the chart
- `<chart>-version`: compares `appVersion` to a nixpkgs package, if `appPackage` is set
- `<chart>-<name>`: anything you add under `extraChecks`

## Adding another chart

```sh
helm create my-other-chart
```

```nix
helmCharts.charts.my-other-chart.path = ./my-other-chart;
```

`helm create` generates templates named after the chart. Everything the module
needs is read from `Chart.yaml` (`version`, `appVersion`), so there is nothing
else to configure.

## Releasing

Release notes are managed with [towncrier](https://towncrier.readthedocs.io).

1. Add a news fragment for every change:

   ```sh
   towncrier create
   ```

2. Bump `version` in the chart's `Chart.yaml`.
3. Run the release script for the chart:

   ```sh
   tag-release-my-chart
   ```

   It builds the changelog with towncrier, commits everything as
   `chore: Release my-chart <version>` and creates the git tag
   `my-chart-v<version>` (change the prefix with `release.tagPrefix`).

4. Push the commit and the tag.

`get-changelog-my-chart` prints the lines added to the changelog by the last
commit, which is handy for CI release notes.

With several charts that release independently, give each chart its own
`towncrier.toml`, `changelog.d/` and `CHANGELOG.md` in its directory, and set
`release.directory` to that directory.

## Customizing

See the
[build-helm-chart.nix README](https://git.bartoostveen.nl/bart/build-helm-chart.nix)
for more information about the options, package builder and its hooks.
