{
  lib,
  stdenv,
  stdenvNoCC,
  clang,
  llvmPackages,
  fetchFromGitHub,
  fetchurl,
  makeWrapper,
  patchelf,
}:
let
  version = "0.0.19";
  # GNU ld rejects the 0.0.19 dev archive (anomalyco/blood#59).
  clang' = clang.override { bintools = llvmPackages.bintools; };
  source = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    tag = "v${version}";
    hash = "sha256-fkkoHXXP4HP/PY4C1gzUXuVzPj5fdqMgUkXZyRf23iE=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "blood";
  inherit version;

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
    hash = "sha256-HtnBoi8mpd4EkBoM0qxOXchvx03BFRIx0wzAH4ihucg=";
  };

  sourceRoot = ".";
  nativeBuildInputs = [
    patchelf
    makeWrapper
  ];

  # The standard library is sealed against the final compiler bytes.
  dontFixup = true;
  installPhase = ''
    runHook preInstall
    # Blood looks for std-store and share beside the real executable.
    mkdir -p "$out/libexec/blood"
    cp -r blood blood-dev share *LICENSE* THIRD-PARTY-NOTICES.md "$out/libexec/blood/"
    for tool in blood blood-dev; do
      patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} "$out/libexec/blood/$tool"
      makeWrapper "$out/libexec/blood/$tool" "$out/bin/$tool" \
        --prefix PATH : ${lib.makeBinPath [ clang' ]}
    done
    export HOME="$TMPDIR"
    cp -r ${source} checkout
    chmod -R u+w checkout
    cd checkout
    env -i HOME="$HOME" TMPDIR="$TMPDIR" PATH="$PATH" \
      "$out/bin/blood" build --std-store "$out/libexec/blood/std-store"
    runHook postInstall
  '';

  meta.mainProgram = "blood";
}
