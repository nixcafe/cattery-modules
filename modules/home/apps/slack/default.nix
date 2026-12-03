{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.slack;
in
{
  options.${namespace}.apps.slack = {
    enable = lib.mkEnableOption "Slack";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      slack
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        config.directories = [
          "Slack"
        ];
      };
    };

  };

}
