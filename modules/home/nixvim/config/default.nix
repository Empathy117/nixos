{ pkgs, ... }:
{
  imports = [
    ./options.nix
    ./keymaps.nix
    ./ui.nix
    ./navigation.nix
    ./lsp.nix
    ./review.nix
    ./ai-context.nix
  ];

  # 基础检索与 Git 审查二进制，保证 `nix run .#nvim` 独立运行同样开箱即用
  extraPackages = [
    pkgs.fd
    pkgs.git
    pkgs.lazygit
    pkgs.ripgrep
  ];
}
