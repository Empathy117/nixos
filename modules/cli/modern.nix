{ pkgs, ... }:
let
  atuinPkg =
    if pkgs.stdenv.hostPlatform.system == "aarch64-darwin" && pkgs.atuin.version == "18.24.4" then
      # These Pi session-resume tests fail in the macOS Nix build environment.
      pkgs.atuin.overrideAttrs (old: {
        checkFlags = (old.checkFlags or [ ]) ++ [
          "--skip=a_diverged_copy_resumes_only_as_chosen::agent_4_Agent__Pi"
          "--skip=a_session_gone_on_with_elsewhere_catches_up_where_it_came_from::agent_3_Agent__Pi"
        ];
      })
    else
      pkgs.atuin;
  nushellPkg =
    if pkgs.nushell.version == "0.112.1" then
      # Upstream 0.112.1 currently fails its SHLVL test in our build environment.
      pkgs.nushell.overrideAttrs (_: {
        doCheck = false;
      })
    else
      pkgs.nushell;
in
{
  manual.manpages.enable = false;

  programs = {
    fish = {
      enable = true;

      interactiveShellInit = ''
        if test (ulimit -n) -lt 8192
          ulimit -n 8192
        end

        set -g fish_greeting

        set -gx EDITOR vim
        set -gx VISUAL vim

        function setproxy
          set -l host 127.0.0.1
          set -l port 7897
          if test (count $argv) -ge 1
            set host $argv[1]
          end
          if test (count $argv) -ge 2
            set port $argv[2]
          end
          set -gx http_proxy "http://$host:$port"
          set -gx https_proxy "http://$host:$port"
          set -gx all_proxy "socks5://$host:$port"
          set -gx HTTP_PROXY $http_proxy
          set -gx HTTPS_PROXY $https_proxy
          set -gx ALL_PROXY $all_proxy
          echo "Proxy set to $host:$port"
        end

        function unsetproxy
          set -e http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
          echo "Proxy variables cleared"
        end

        if not set -q fish_color_command
          if type -q defaults
            if test (defaults read -g AppleInterfaceStyle 2>/dev/null) = "Dark"
              fish_config theme choose "ayu Mirage"
            else
              fish_config theme choose "Snow Day"
            end
          else
            fish_config theme choose "ayu Mirage"
          end
        end
      '';

      shellAliases = {
        cat = "bat --paging=never";
      };
    };

    starship = {
      enable = true;
      enableFishIntegration = true;
      enableZshIntegration = true;

      settings = {
        add_newline = false;

        format = "$directory$git_branch$git_status$nix_shell$cmd_duration$line_break$character";

        character = {
          success_symbol = "[❯](green)";
          error_symbol = "[❯](red)";
        };

        directory = {
          truncation_length = 3;
          truncation_symbol = "…/";
          style = "bold blue";
        };

        git_branch = {
          symbol = " ";
          style = "bold purple";
        };

        nix_shell = {
          symbol = " ";
          format = "[$symbol$state]($style) ";
          style = "bold cyan";
        };

        cmd_duration = {
          min_time = 500;
          format = "[$duration]($style) ";
          style = "yellow";
        };
      };
    };

    bat = {
      enable = true;
      config = {
        pager = "less -FR";
        theme = "TwoDark";
      };
    };

    eza = {
      enable = true;
      git = true;
      icons = "auto";
      extraOptions = [
        "--group-directories-first"
        "--header"
      ];
    };

    zoxide = {
      enable = true;
      enableFishIntegration = true;
      enableZshIntegration = true;
    };

    fd = {
      enable = true;
      hidden = true;
      ignores = [
        ".git/"
        "node_modules/"
        "target/"
      ];
    };

    fzf = {
      enable = true;
      enableFishIntegration = true;
      enableZshIntegration = true;

      defaultCommand = "fd --type f --hidden --follow --exclude .git";
      fileWidget.command = "fd --type f --hidden --follow --exclude .git";
      changeDirWidget.command = "fd --type d --hidden --follow --exclude .git";
      historyWidget.command = "";

      defaultOptions = [
        "--height 40%"
        "--layout=reverse"
        "--border"
      ];

      fileWidget.options = [
        "--preview 'bat --style=numbers --color=always --line-range :200 {}'"
      ];

      changeDirWidget.options = [
        "--preview 'eza --tree --level=2 --color=always --icons {} | head -200'"
      ];
    };

    atuin = {
      enable = true;
      package = atuinPkg;
      enableFishIntegration = true;
      enableZshIntegration = true;
    };

    yazi = {
      enable = true;
      enableFishIntegration = true;
      shellWrapperName = "y";
      settings = {
        manager = {
          ratio = [
            1
            4
            3
          ];
          sort_by = "modified";
          sort_reverse = true;
          sort_dir_first = true;
          show_hidden = false;
          show_symlink = true;
          linemode = "git";
          scrolloff = 2;
        };
        preview = {
          max_width = 1200;
          max_height = 900;
        };
        plugin = {
          prepend_fetchers = [
            {
              id = "git";
              url = "*";
              run = "git";
            }
            {
              id = "git";
              url = "*/";
              run = "git";
            }
          ];
        };
      };
      keymap = {
        mgr.prepend_keymap = [
          {
            on = [
              "g"
              "l"
            ];
            run = "shell --block -- lazygit";
            desc = "Lazygit";
          }
          {
            on = [
              "R"
              "p"
              "p"
            ];
            run = "plugin sudo -- paste";
            desc = "Sudo paste";
          }
          {
            on = [
              "R"
              "P"
            ];
            run = "plugin sudo -- paste --force";
            desc = "Sudo paste (force)";
          }
          {
            on = [
              "R"
              "r"
            ];
            run = "plugin sudo -- rename";
            desc = "Sudo rename";
          }
          {
            on = [
              "R"
              "p"
              "l"
            ];
            run = "plugin sudo -- link";
            desc = "Sudo link";
          }
          {
            on = [
              "R"
              "p"
              "r"
            ];
            run = "plugin sudo -- link --relative";
            desc = "Sudo link (relative)";
          }
          {
            on = [
              "R"
              "p"
              "L"
            ];
            run = "plugin sudo -- hardlink";
            desc = "Sudo hardlink";
          }
          {
            on = [
              "R"
              "a"
            ];
            run = "plugin sudo -- create";
            desc = "Sudo create";
          }
          {
            on = [
              "R"
              "d"
            ];
            run = "plugin sudo -- remove";
            desc = "Sudo trash";
          }
          {
            on = [
              "R"
              "D"
            ];
            run = "plugin sudo -- remove --permanently";
            desc = "Sudo delete";
          }
          {
            on = [
              "R"
              "m"
            ];
            run = "plugin sudo -- chmod";
            desc = "Sudo chmod";
          }
        ];
      };
      plugins = {
        git = pkgs.yaziPlugins.git;
        "full-border" = pkgs.yaziPlugins."full-border";
        githead = pkgs.yaziPlugins.githead;
        sudo = pkgs.yaziPlugins.sudo;
      };
      initLua = ''
        require("full-border"):setup()
        require("git"):setup()
        require("githead"):setup()
      '';
    };

    direnv = {
      enable = true;
      silent = true;
      nix-direnv.enable = true;
      enableZshIntegration = true;
    };
  };

  home.packages = [
    pkgs.ripgrep
    nushellPkg
    pkgs.yt-dlp-light
    pkgs.ffmpeg
    pkgs.deno
    (pkgs.writeShellScriptBin "nix-clean" (builtins.readFile ../../scripts/nix-clean.sh))
  ];
}
