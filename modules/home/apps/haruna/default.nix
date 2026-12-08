{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.apps.haruna;
in
{
  options.${namespace}.apps.haruna = {
    enable = lib.mkEnableOption "the Haruna video player";
    package = lib.mkPackageOption pkgs "haruna" { };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = [ cfg.package ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        config.directories = [ "haruna" ];
        data.directories = [ "haruna" ];
      };
    };
  };
}
