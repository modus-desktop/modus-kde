{
  description = "Modus themes for KDE Plasma";

  inputs = {
    flake-parts = {
      inputs = {
        nixpkgs-lib = {
          follows = "nixpkgs";
        };
      };

      url = "git+https://github.com/hercules-ci/flake-parts.git?ref=main";
    };

    nixpkgs = {
      url = "git+https://github.com/NixOS/nixpkgs.git?ref=nixpkgs-unstable";
    };
  };

  outputs =
    inputs@{
      flake-parts,
      ...
    }:
    let
      inherit (flake-parts.lib)
        mkFlake
        ;

      mkPackage =
        {
          lib,
          python3,
          stdenvNoCC,
        }:
        let
          inherit (lib)
            fileset
            licenses
            platforms
            ;
        in
        stdenvNoCC.mkDerivation {
          pname = "modus-kde";
          version = "0.1.0";

          src = fileset.toSource {
            root = ./.;

            fileset = fileset.unions [
              ./Makefile
              ./src
            ];
          };

          nativeBuildInputs = [
            python3
          ];

          dontConfigure = true;

          makeFlags = [
            "PREFIX=${placeholder "out"}"
          ];

          meta = {
            description = "Modus themes for KDE Plasma";
            license = licenses.mit;
            platforms = platforms.linux;
          };
        };

      projectRoot = ./.;
    in
    mkFlake
      {
        inherit
          inputs
          ;

        specialArgs = {
          inherit
            projectRoot
            ;
        };
      }
      {
        imports = [
          flake-parts.flakeModules.partitions
        ];

        flake = {
          overlays = {
            default = final: _: {
              modus-kde = final.callPackage mkPackage { };
            };
          };
        };

        partitionedAttrs = {
          checks = "tool";
          devShells = "tool";
          formatter = "tool";
        };

        partitions = {
          tool = {
            extraInputsFlake = ./tool;
            module = ./tool/flake-module.nix;
          };
        };

        perSystem =
          {
            pkgs,
            ...
          }:
          let
            modus-kde = pkgs.callPackage mkPackage { };
          in
          {
            packages = {
              inherit
                modus-kde
                ;

              default = modus-kde;
            };
          };

        systems = [
          "x86_64-linux"
        ];
      };
}
