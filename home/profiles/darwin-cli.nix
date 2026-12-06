{
  config,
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
  home = {
    username = "empathy";
    homeDirectory = "/Users/empathy";
    stateVersion = "25.11";

    packages = [
      pptPython
      pkgs.poppler-utils
      pkgs.pi-coding-agent
      # GNU coreutils：macOS 不自带 timeout，后台任务需要它来限时
      # （unprefixed，会在 PATH 里优先于 /usr/bin 的 BSD 版本）
      pkgs.coreutils
    ];

    sessionVariables.NODE_PATH = "${pptxNodeModules}/node_modules";

    sessionPath = [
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
