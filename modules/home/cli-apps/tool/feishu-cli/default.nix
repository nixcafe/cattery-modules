{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.feishu-cli;
in
{
  options.${namespace}.cli-apps.tool.feishu-cli = {
    enable = lib.mkEnableOption "the Feishu CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      feishu-cli
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".feishu-cli"
      ];
    };
  };

}
