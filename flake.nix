{
  description = "Blood compiler and standard library for x86_64 Linux";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      version = "0.0.27";
      # GNU ld rejects the 0.0.19 dev archive (anomalyco/blood#59).
      clang = pkgs.clang.override { bintools = pkgs.llvmPackages.bintools; };
      source = pkgs.fetchFromGitHub {
        owner = "anomalyco";
        repo = "blood";
        tag = "v${version}";
        hash = "sha256-onDZC4SWZTPl+WukxfovIW8tPT4YfK7+IycLfOce7hY=";
      };
      blood = pkgs.stdenvNoCC.mkDerivation {
        pname = "blood";
        inherit version;

        src = pkgs.fetchurl {
          url = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
          hash = "sha256-z47YQkt6a/KEJcNGS6n01MAFvQo8QkoU32Euzg4oh4o=";
        };

        sourceRoot = ".";
        nativeBuildInputs = [
          pkgs.patchelf
          pkgs.makeWrapper
        ];

        # The standard library is sealed against the final compiler bytes.
        dontFixup = true;
        installPhase = ''
          runHook preInstall
          # Blood looks for std-store and share beside the real executable.
          mkdir -p "$out/libexec/blood"
          cp -r blood blood-dev share *LICENSE* THIRD-PARTY-NOTICES.md "$out/libexec/blood/"
          for tool in blood blood-dev; do
            patchelf --set-interpreter ${pkgs.stdenv.cc.bintools.dynamicLinker} "$out/libexec/blood/$tool"
            makeWrapper "$out/libexec/blood/$tool" "$out/bin/$tool" \
              --prefix PATH : ${pkgs.lib.makeBinPath [ clang ]}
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
      };
    in
    {
      packages.${system} = {
        inherit blood;
        default = blood;
      };

      checks.${system}.hello = pkgs.runCommand "blood-hello" { nativeBuildInputs = [ blood ]; } ''
        export HOME="$TMPDIR"
        blood new hello
        cd hello
        blood test
        blood run > "$out"
      '';
    };
}
