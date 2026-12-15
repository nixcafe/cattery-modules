{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  cfg = config.${namespace}.cli-apps.tool.cursor-cli;
in
{
  options.${namespace}.cli-apps.tool.cursor-cli = {
    enable = lib.mkEnableOption "the Cursor CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      pkgs.cursor-cli
    ]
    ++ lib.optionals isLinux [ pkgs.bubblewrap ];

    # Cursor CLI uses ~/.cursor for MCP config and worktrees, and shares
    # ~/.config/Cursor with the Cursor editor.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".cursor"
      ];
      xdg.config.directories = [
        "Cursor"
      ];
    };
  };
}
