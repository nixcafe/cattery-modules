{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.hmcl;
in
{
  options.${namespace}.apps.hmcl = {
    enable = lib.mkEnableOption "the HMCL Minecraft launcher";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      hmcl
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        data.directories = [
          "hmcl"
        ];
      };
      directories = [
        ".hmcl"
        ".minecraft"
      ];
    };

  };

}
