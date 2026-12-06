# Shared Home Manager profile for Linux/WSL user environments.
{ pkgs, ... }:
{
  home.packages = [ pkgs.python314 ];
  home.stateVersion = "25.11";

  imports = [
    ./shared-cli.nix
  ];
}
