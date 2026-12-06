{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    concatStringsSep
    getExe
    makeBinPath
    map
    pipe
    removeAttrs
    ;

  inherit (lib.generators)
    toINIWithGlobalSection
    ;

  inherit (pkgs)
    writeText
    ;

  formatters = with pkgs; [
    mbake
    nixfmt
    prettier
    ruff
  ];

  json = pkgs.formats.json { };

  toml = pkgs.formats.toml { };
in
{
  commands = with pkgs; [
    {
      category = "[build]";
      help = "Build and install themes via Makefile";
      package = gnumake;
    }
    {
      category = "[build]";
      help = "Generate KDE theme files from palettes";
      package = python3;
    }
    {
      category = "[tools]";
      package = editorconfig-checker;
    }
    {
      category = "[tools]";
      package = git;
    }
    {
      category = "[tools]";
      help = "Format Makefiles";
      package = mbake;
    }
    {
      category = "[tools]";
      help = "Format JSON files";
      package = prettier;
    }
    {
      category = "[tools]";
      help = "Format Python scripts";
      package = ruff;
    }
    {
      category = "[tools]";
      package = treefmt;
    }
  ];

  files = {
    editorconfig = {
      data = {
        root = true;

        "*" = {
          charset = "utf-8";
          end_of_line = "lf";
          indent_size = 8;
          indent_style = "tab";
          insert_final_newline = true;
          max_line_length = 70;
          tab_width = 8;
        };

        "*.in" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
        };

        "*.json" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
        };

        "*.lock" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = "unset";
          tab_width = 2;
        };

        "*.md" = {
          indent_size = "unset";
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
          trim_trailing_whitespace = false;
        };

        "*.nix" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
        };

        "*.py" = {
          indent_size = 4;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 4;
        };

        "*.qml" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
        };

        "*.toml" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
        };

        "*.{yaml,yml}" = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = 80;
          tab_width = 2;
        };

        COPYING = {
          max_line_length = "unset";
        };

        Makefile = {
          indent_size = 8;
          indent_style = "tab";
          max_line_length = 80;
          tab_width = 8;
        };

        README = {
          indent_size = 2;
          indent_style = "space";
          max_line_length = "unset";
          tab_width = 2;
          trim_trailing_whitespace = false;
        };
      };

      generator =
        data:
        let
          value = {
            globalSection = {
              root = data.root or true;
            };

            sections = removeAttrs data [
              "root"
            ];
          };
        in
        writeText ".editorconfig" (
          toINIWithGlobalSection { } value
        );

      packages = with pkgs; [
        editorconfig-checker
      ];

      path = ".editorconfig";
    };

    mbake = {
      data = {
        debug = false;
        gnu_error_format = true;
        verbose = false;
        wrap_error_messages = false;

        formatter = {
          align_across_comments = false;
          align_variable_assignments = false;
          auto_insert_phony_declarations = false;
          ensure_final_newline = true;
          fix_missing_recipe_tabs = true;
          group_phony_declarations = false;
          indent_nested_conditionals = false;
          max_consecutive_empty_lines = 2;
          max_line_length = 80;
          normalize_empty_lines = true;
          normalize_line_continuations = true;
          phony_at_top = false;
          remove_trailing_whitespace = true;
          space_after_colon = true;
          space_around_assignment = true;
          space_before_colon = false;
          tab_width = 8;
        };
      };

      generator = toml.generate ".bake.toml";

      packages = with pkgs; [
        mbake
      ];

      path = ".bake.toml";
    };

    prek = {
      data = {
        default_install_hook_types = [
          "pre-commit"
        ];

        repos = [
          {
            hooks = [
              {
                entry = "treefmt --fail-on-change";
                id = "treefmt";
                language = "system";
                name = "treefmt";
                require_serial = true;

                stages = [
                  "pre-commit"
                ];
              }
            ];

            repo = "local";
          }
        ];
      };

      deps = [
        "treefmt"
      ];

      generator = toml.generate "prek.toml";

      hook =
        let
          inherit (pkgs)
            git
            prek
            runtimeShell
            writeScript
            ;

          mkInstall = stage: ''
            if hooksDir="$(
              ${getExe git} -C "$PRJ_ROOT" \
                rev-parse --path-format=absolute --git-path hooks \
                2>/dev/null
            )"; then
              mkdir -p "$hooksDir"
              ln -sf "${mkScript stage}" "$hooksDir/${stage}"
            fi
          '';

          mkScript =
            stage:
            writeScript "prek-${stage}" ''
              #!${runtimeShell}
              if [ "''${PREK:-}" = "0" ] || [ "''${LEFTHOOK:-}" = "0" ]; then
                exit 0
              fi

              repoRoot="$(${getExe git} rev-parse --show-toplevel)" || exit 1
              export PATH=${
                makeBinPath (
                  formatters
                  ++ (with pkgs; [
                    git
                    treefmt
                  ])
                )
              }:"$PATH"

              gitDir="$(
                ${getExe git} -C "$repoRoot" \
                  rev-parse --absolute-git-dir \
                  2>/dev/null || true
              )"

              if [ -n "$gitDir" ]; then
                if [ -e "$gitDir/MERGE_HEAD" ] \
                  || [ -d "$gitDir/rebase-apply" ] \
                  || [ -d "$gitDir/rebase-merge" ]; then
                  exit 0
                fi

                ref="$(
                  ${getExe git} -C "$repoRoot" \
                    symbolic-ref --quiet --short HEAD \
                    2>/dev/null || true
                )"

                if [ "$ref" = "update_flake_lock_action" ]; then
                  exit 0
                fi
              fi

              exec ${getExe prek} -C "$repoRoot" run --stage "${stage}" "$@"
            '';
        in
        pipe
          config.files.prek.data.default_install_hook_types
          [
            (map mkInstall)
            (concatStringsSep "\n")
          ];

      packages = with pkgs; [
        git
        prek
      ];

      path = "prek.toml";
    };

    prettier = {
      data = {
        endOfLine = "lf";
        printWidth = 80;
        singleQuote = true;
        tabWidth = 2;
        trailingComma = "all";
        useTabs = false;
      };

      generator = json.generate ".prettierrc.json";

      packages = with pkgs; [
        prettier
      ];

      path = ".prettierrc.json";
    };

    treefmt = {
      data = {
        formatter =
          let
            mbakeConfig = toString config.files.mbake.file;

            prettierConfig = toString config.files.prettier.file;
          in
          {
            json = {
              command = "prettier";

              excludes = [
                "flake.lock"
                "tool/flake.lock"
              ];

              includes = [
                "*.json"
              ];

              options = [
                "--write"
                "--config"
                prettierConfig
              ];
            };

            makefile = {
              command = "mbake";

              includes = [
                "GNUmakefile"
                "Makefile"
                "*.mk"
              ];

              options = [
                "format"
                "--config"
                mbakeConfig
              ];
            };

            nix = {
              command = "nixfmt";

              includes = [
                "*.nix"
              ];

              options = [
                "--width=50"
              ];
            };

            python = {
              command = "ruff";

              includes = [
                "*.py"
              ];

              options = [
                "format"
                "--line-length"
                "80"
                "--no-cache"
              ];
            };
          };
      };

      deps = [
        "mbake"
        "prettier"
      ];

      generator = toml.generate "treefmt.toml";

      packages =
        formatters
        ++ (with pkgs; [
          treefmt
        ]);

      path = "treefmt.toml";
    };
  };
}
