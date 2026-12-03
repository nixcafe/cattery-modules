{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.opencode-desktop;
in
{
  options.${namespace}.apps.opencode-desktop = {
    enable = lib.mkEnableOption "OpenCode Desktop";
    package = lib.mkPackageOption pkgs "opencode-desktop" { };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      cfg.package
    ];

    # OpenCode Desktop is an Electron client for the same server as the CLI, so it
    # shares sessions, configuration, and state with `cli-apps.tool.opencode`.
    # Electron keeps its userData (window state and the staged CLI executable)
    # in $XDG_CONFIG_HOME/ai.opencode.desktop.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        config.directories = [
          "ai.opencode.desktop"
        ];
        data.directories = [
          "opencode"
        ];
        state.directories = [
          "opencode"
        ];
      };
    };
  };
}
