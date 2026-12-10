_: {
  imports = [
    ../../modules/home/cli.nix
    ../../modules/home/git.nix
    ../../modules/home/ssh.nix
    ../../modules/home/ssh-key.nix
    ../../modules/home/zsh.nix
    ../../modules/home/nodejs
    ../../modules/home/opencode.nix
    ../../modules/home/opencode-config.nix
    ../../modules/home/pi
    ../../modules/home/agent-skills.nix
    ../../modules/home/nixvim
  ];

  programs.pi.enable = true;
}
