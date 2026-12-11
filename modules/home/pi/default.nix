{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.pi;
in
{
  imports = [
    ./settings.nix
    ./extensions.nix
    ./prompts.nix
  ];

  options.programs.pi = {
    enable = lib.mkEnableOption "Pi coding agent CLI and modular configuration";

    installPackage = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Expose the Pi package in the user profile.";
    };

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.pi-coding-agent;
      description = "The Pi package used for bundled extensions and optional CLI installation.";
    };

    settings = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Overrides merged into ~/.pi/agent/settings.json.";
    };

    extensions = {
      safetyGuard = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Prompt before destructive bash commands and protected path edits.";
      };

      handoff = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Enable /handoff to transfer focused context into a fresh session.";
      };

      gitCheckpoint = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Create lightweight git stash checkpoints per turn for /fork rollback.";
      };

      planMode = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Enable /plan (Ctrl+Alt+P) read-only exploration and tracked execution mode.";
      };

      notify = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Send native terminal notification (OSC 777/99) when a run settles.";
      };
    };

    prompts.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install lightweight /review, /commit, and /fix prompt templates.";
    };

    appendSystemPrompt = lib.mkOption {
      type = lib.types.nullOr lib.types.lines;
      default = ''
        ## Working Habits
        - Read relevant files before editing; prefer small, surgical changes over broad rewrites.
        - Verify edits with the smallest targeted check or test before reporting completion.
        - Never commit secrets or run destructive git/filesystem commands without explicit confirmation.
        - Keep responses concise and direct.
      '';
      description = "Concise instructions written to ~/.pi/agent/APPEND_SYSTEM.md (null to disable).";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.optional cfg.installPackage cfg.package;

    home.file = lib.mkIf (cfg.appendSystemPrompt != null) {
      ".pi/agent/APPEND_SYSTEM.md".text = cfg.appendSystemPrompt;
    };
  };
}
