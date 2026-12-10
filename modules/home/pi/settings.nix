{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.pi;

  defaultSettings = {
    "$schema" = "https://pi.dev/schemas/settings.schema.json";
    theme = "system";
    defaultThinkingLevel = "medium";
    hideThinkingBlock = true;
    cacheWarming = "idle";
    steeringMode = "all";
    followUpMode = "all";
    doubleEscapeAction = "tree";
    quietStartup = "header";
    collapseChangelog = true;
    compaction = {
      enabled = true;
      reserveTokens = 16384;
      keepRecentTokens = 20000;
    };
    terminal = {
      showTerminalProgress = true;
    };
    notices = {
      cacheMisses = true;
    };
  };

  mergedSettings = lib.recursiveUpdate defaultSettings cfg.settings;
  managedSettingsFile = pkgs.writeText "pi-settings.json" (builtins.toJSON mergedSettings);
in
{
  config = lib.mkIf cfg.enable {
    # Merge declarative defaults into ~/.pi/agent/settings.json while keeping the file
    # writable for Pi's interactive /settings, /model, and lastChangelogVersion updates.
    home.activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      settings_dir="$HOME/.pi/agent"
      settings_file="$settings_dir/settings.json"
      mkdir -p "$settings_dir"
      if [ -f "$settings_file" ] && ${pkgs.jq}/bin/jq -e 'type == "object"' "$settings_file" >/dev/null 2>&1; then
        tmp_file="$(mktemp)"
        ${pkgs.jq}/bin/jq -s '.[0] * .[1]' "$settings_file" ${managedSettingsFile} > "$tmp_file"
        mv "$tmp_file" "$settings_file"
      else
        cp ${managedSettingsFile} "$settings_file"
        chmod 644 "$settings_file"
      fi
    '';
  };
}
