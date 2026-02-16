{
  description = "Opinionated Nix(OS) prelude library";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    nix-unit = {
      url = "github:nix-community/nix-unit";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-parts.follows = "flake-parts";
      };
    };
  };

  nixConfig.extra-experimental-features = [ "pipe-operators" ];

  outputs =
    inputs@{
      self,
      flake-parts,
      nixpkgs,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      imports = [
        inputs.nix-unit.modules.flake.default
      ];
      perSystem =
        { pkgs, lib, ... }:
        {
          nix-unit.inputs = {
            inherit (inputs) nixpkgs flake-parts nix-unit;
          };
          packages.docs = pkgs.runCommand "prelude-docs" { nativeBuildInputs = [ pkgs.nixdoc ]; } ''
            mkdir $out

            ${
              self.lib.fs.getNonDefaultNixFiles ./lib
              |> map (
                filePath:
                let
                  name = builtins.baseNameOf filePath |> lib.removeSuffix ".nix";
                in
                "nixdoc --file ${filePath} --prefix ${lib.escapeShellArg "prelude"} --description ${lib.escapeShellArg "prelude - ${name}"} --category ${name} > $out/${name}.md"
              )
              |> builtins.concatStringsSep "\n"
            }
          '';
        };
      flake = {
        tests = import ./tests {
          inherit (nixpkgs) lib;
          prelude = self.lib;
        };
        overlays.default = final: prev: {
          lib = prev.lib.extend (
            _: _: {
              prelude = import ./lib { inherit (final) lib; };
            }
          );
        };
        lib =
          let
            overlayedLib = nixpkgs.lib.extend (
              _: _: {
                prelude = import ./lib { lib = overlayedLib; };
              }
            );
          in
          import ./lib {
            lib = overlayedLib;
          };
      };
    };
}
