{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkOption
    mkPackageOption
    types
    ;

  cfg = config.${namespace}.cli-apps.tool.tea;
in
{
  options.${namespace}.cli-apps.tool.tea = with types; {
    enable = mkEnableOption "tea, the Gitea CLI";
    package = mkPackageOption pkgs "tea" { };
    gitCredentialHelper = {
      enable = mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to register tea as the Git credential helper for the listed hosts.";
      };
      hosts = mkOption {
        type = listOf str;
        default = [ "https://gitea.com" ];
        description = "Gitea hosts that use the tea credential helper.";
        example = [
          "https://gitea.com"
          "https://gitea.example.com"
        ];
      };
    };
    persistence = mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    programs.git.settings.credential = lib.mkIf cfg.gitCredentialHelper.enable (
      builtins.listToAttrs (
        map (
          host:
          lib.nameValuePair host {
            helper = [
              ""
              "${cfg.package}/bin/tea login helper"
            ];
          }
        ) cfg.gitCredentialHelper.hosts
      )
    );

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.directories = [
        "tea"
      ];
    };
  };

}
