{
  config,
  lib,
  ...
}:
let
  cfg = config.programs.pi;
  ext = cfg.extensions;
  bundledExamples = "${cfg.package}/share/pi/examples/extensions";
in
{
  config = lib.mkIf cfg.enable {
    home.file = lib.mkMerge [
      (lib.mkIf ext.safetyGuard {
        ".pi/agent/extensions/safety-guard.ts".source = ./extensions/safety-guard.ts;
      })

      (lib.mkIf ext.handoff {
        ".pi/agent/extensions/handoff.ts".source = "${bundledExamples}/handoff.ts";
      })

      (lib.mkIf ext.gitCheckpoint {
        ".pi/agent/extensions/git-checkpoint.ts".source = "${bundledExamples}/git-checkpoint.ts";
      })

      (lib.mkIf ext.planMode {
        ".pi/agent/extensions/plan-mode".source = "${bundledExamples}/plan-mode";
      })

      (lib.mkIf ext.notify {
        ".pi/agent/extensions/notify.ts".source = "${bundledExamples}/notify.ts";
      })
    ];
  };
}
