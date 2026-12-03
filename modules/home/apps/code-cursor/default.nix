{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.code-cursor;
in
{
  options.${namespace}.apps.code-cursor = {
    enable = lib.mkEnableOption "the Cursor editor";
    defaultEditor = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to set Cursor as {env}`EDITOR`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home = {
      packages = with pkgs; [
        code-cursor
      ];

      sessionVariables = lib.mkIf cfg.defaultEditor {
        EDITOR = "cursor --new-window --wait";
        VISUAL = "$EDITOR";
      };
    };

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
