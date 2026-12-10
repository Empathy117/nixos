{
  config,
  lib,
  ...
}:
let
  cfg = config.programs.pi;
in
{
  config = lib.mkIf (cfg.enable && cfg.prompts.enable) {
    home.file = {
      ".pi/agent/prompts/review.md".text = ''
        ---
        description: Review uncommitted or staged git changes
        argument-hint: "[focus]"
        ---
        Inspect the current git diff (`git status --short`, `git diff --staged`, and `git diff`).
        Review the changes focusing on ''${1:-correctness, edge cases, security, and minimal diff}.
        Report only concrete, actionable findings with file paths and line references. Do not edit files unless asked.
      '';

      ".pi/agent/prompts/commit.md".text = ''
        ---
        description: Draft and create an atomic Conventional Commit
        argument-hint: "[scope-or-note]"
        ---
        Inspect `git status --short` and `git diff --staged` (or `git diff` if nothing is staged).
        Propose a concise Conventional Commit message (`feat:`, `fix:`, `refactor:`, `chore:`, etc.)''${1:+ taking into account: $1}.
        Show the proposed message and files to be committed, and ask for confirmation before running `git commit`.
      '';

      ".pi/agent/prompts/fix.md".text = ''
        ---
        description: Reproduce-first debugging and minimal fix
        argument-hint: "<symptom-or-error>"
        ---
        Debug the issue: ''${@:-check the latest failure in this workspace}.

        Follow a tight loop:
        1. Reproduce the failure with the smallest targeted command or test.
        2. Identify the root cause before editing.
        3. Apply the minimal, clean fix.
        4. Re-run the reproduction and relevant checks to verify.
      '';
    };
  };
}
