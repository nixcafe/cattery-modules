{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.shell.atuin;
in
{
  options.${namespace}.cli-apps.shell.atuin = {
    enable = lib.mkEnableOption "atuin";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs = {
      atuin = {
        enable = true;
        settings = {
          auto_sync = true; # Requires `atuin login -u <USERNAME>`.
          enter_accept = true;
          style = "compact";
        };
      };
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.data.directories = [ "atuin" ];
    };
  };

}
