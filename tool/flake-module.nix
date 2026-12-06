{
  inputs,
  projectRoot,
  ...
}:
let
  inherit (inputs)
    infix
    ;
in
{
  imports = [
    infix.flakeModules.devshell
    ./formatter.nix
  ];

  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    let
      inherit (pkgs)
        runCommand
        ;

      editorconfigFile =
        config.devshells.default.files.editorconfig.file;

      treefmtConfig =
        config.devshells.default.files.treefmt;
    in
    {
      checks = {
        editorconfig =
          runCommand "editorconfig-check"
            {
              nativeBuildInputs = with pkgs; [
                editorconfig-checker
              ];
            }
            ''
              workdir="$(mktemp -d)"
              cp -r ${projectRoot}/. "$workdir"
              chmod -R u+w "$workdir"
              ln -sfn ${editorconfigFile} "$workdir/.editorconfig"
              cd "$workdir"
              editorconfig-checker \
                -exclude '^\.git/'
              touch "$out"
            '';

        formatting =
          runCommand "formatting-check"
            {
              nativeBuildInputs = treefmtConfig.packages;
            }
            ''
              treefmt \
                --config-file=${treefmtConfig.file} \
                --tree-root=${projectRoot} \
                --no-cache \
                --fail-on-change
              touch "$out"
            '';
      };

      devshells = {
        default = ./devshells/default.nix;
      };
    };
}
