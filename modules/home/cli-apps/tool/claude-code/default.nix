{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.claude-code;
in
{
  options.${namespace}.cli-apps.tool.claude-code = {
    enable = lib.mkEnableOption "Claude Code";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      claude-code
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".claude"
      ];
      files = [
        ".claude.json"
      ];
    };
  };

}
