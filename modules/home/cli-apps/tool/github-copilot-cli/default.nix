{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.github-copilot-cli;
in
{
  options.${namespace}.cli-apps.tool.github-copilot-cli = {
    enable = lib.mkEnableOption "the GitHub Copilot CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      github-copilot-cli
    ];

    # CLI config, logs, and MCP config live under ~/.copilot.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".copilot"
      ];
    };
  };
}
