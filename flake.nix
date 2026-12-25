{
  description = "Blood compiler and standard library for x86_64 Linux";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      blood = pkgs.callPackage ./package.nix { };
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
