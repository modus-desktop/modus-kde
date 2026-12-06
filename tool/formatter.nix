{
  ...
}:
{
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (config.devshells.default.files.treefmt)
        file
        packages
        ;

      inherit (lib)
        makeBinPath
        ;

      inherit (pkgs)
        treefmt
        writeShellScriptBin
        ;
    in
    {
      formatter = writeShellScriptBin "treefmt" ''
        set -euo pipefail
        export PATH=${makeBinPath packages}
        exec ${treefmt}/bin/treefmt \
          --config-file=${file} \
          --tree-root-file=flake.nix \
          "$@"
      '';
    };
}
