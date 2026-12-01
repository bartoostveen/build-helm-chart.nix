{
  lib,
  stdenv,
  mdbook,
  optionsDoc,
}:

stdenv.mkDerivation {
  pname = "build-helm-chart-docs";
  version = "unstable";

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ./.
      ../README.md
    ];
  };
  sourceRoot = "source/docs";

  nativeBuildInputs = [ mdbook ];

  dontConfigure = true;
  dontFixup = true;

  buildPhase = ''
    runHook preBuild
    cat ${./options-intro.md} ${optionsDoc.optionsCommonMark} > src/options.md
    mdbook build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    cp -r book $out
    runHook postInstall
  '';

  meta = {
    description = "build-helm-chart.nix documentation";
    platforms = lib.platforms.all;
  };
}
