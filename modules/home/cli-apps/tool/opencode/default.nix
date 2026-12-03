{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.opencode;
in
{
  options.${namespace}.cli-apps.tool.opencode = {
    enable = lib.mkEnableOption "OpenCode";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.opencode = {
      enable = true;
      web.enable = true;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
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
