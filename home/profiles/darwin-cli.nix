{
  config,
  lib,
  pkgs,
  ...
}:
let
  pptxNodeModules = pkgs.importNpmLock.buildNodeModules {
    npmRoot = ../../pkgs/pptxgenjs;
    nodejs = config.programs.nodejs.package;
  };
  pptPython = pkgs.python314.withPackages (
    ps: with ps; [
      python-pptx
      lxml
      markitdown
      pypdfium2
      pdf2image
      pillow
      matplotlib
      plotly
    ]
  );

  updateAgents = pkgs.writeShellApplication {
    name = "update-agents";
    runtimeInputs = [
      pkgs.curl
      config.programs.nodejs.package
    ];
    text = ''
      export PATH="$HOME/.local/bin:$PATH"
      export CODEX_INSTALL_DIR="$HOME/.local/bin"
      export CODEX_NON_INTERACTIVE=1

      install_agent() {
        curl -fsSL "$1" | "$2"
      }

      update_agy() {
        if [[ -x "$HOME/.local/bin/agy" ]]; then
          "$HOME/.local/bin/agy" update
        else
          install_agent https://antigravity.google/cli/install.sh bash
        fi
      }

      update_pi() {
        if [[ -x "$HOME/.local/bin/pi" ]]; then
          "$HOME/.local/bin/pi" update
        else
          install_agent https://pi.dev/install.sh sh
        fi
      }

      update_agent() {
        case "$1" in
          agy) update_agy ;;
          pi) update_pi ;;
          codex) install_agent https://chatgpt.com/codex/install.sh sh ;;
        esac
      }

      status=0
      for agent in agy pi codex; do
        printf '\n==> %s\n' "$agent"
        if ! update_agent "$agent" || ! "$HOME/.local/bin/$agent" --version; then
          printf 'Update or version check failed for %s\n' "$agent" >&2
          status=1
        fi
      done
      exit "$status"
    '';
  };

  ghosttyConfig = ''
    theme = "light:Catppuccin Latte,dark:Catppuccin Mocha"

    term = xterm-256color

    font-family = ""
    font-family = "Maple Mono NF CN"
    font-family = "JetBrainsMono Nerd Font Mono"
    font-size = 14

    command = /run/current-system/sw/bin/fish

    window-padding-x = 12
    window-padding-y = 12
    window-padding-balance = true

    window-colorspace = display-p3

    background-opacity = 0.8
    background-opacity-cells = true
    background-blur = 8

    cursor-style = bar
    adjust-cursor-thickness = 3
    cursor-style-blink = false
    cursor-opacity = 0.85

    window-save-state = always

    macos-titlebar-style = transparent
    macos-titlebar-proxy-icon = hidden
    macos-option-as-alt = left

    macos-icon = glass

    keybind = global:alt+enter=new_window
  '';

in
{
  programs.pi.installPackage = false;

  home = {
    username = "empathy";
    homeDirectory = "/Users/empathy";
    stateVersion = "25.11";

    packages = [
      updateAgents
      pptPython
      pkgs.poppler-utils
      # GNU coreutils：macOS 不自带 timeout，后台任务需要它来限时
      # （unprefixed，会在 PATH 里优先于 /usr/bin 的 BSD 版本）
      pkgs.coreutils
    ];

    sessionVariables.NODE_PATH = "${pptxNodeModules}/node_modules";

    sessionPath = lib.mkBefore [
      "${config.home.homeDirectory}/.local/bin"
      "/etc/profiles/per-user/${config.home.username}/bin"
    ];

    file."Library/Application Support/com.mitchellh.ghostty/config" = {
      text = ghosttyConfig;
      force = true;
    };
  };

  targets.darwin.linkApps.enable = false;

  xdg.configFile."ghostty/config".text = ghosttyConfig;

  imports = [
    ./shared-cli.nix
    ../../modules/vscode/gui.nix
  ];
}
