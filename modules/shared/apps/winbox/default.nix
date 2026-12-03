{
  config,
  lib,
  namespace,
  pkgs,
  purr,
  ...
}:
let
  inherit (purr.meta) isLinux;
  inherit (lib) optionalAttrs;

  cfg = config.${namespace}.apps.winbox;
in
{
  options.${namespace}.apps.winbox = {
    enable = lib.mkEnableOption "WinBox";
    package = lib.mkPackageOption pkgs "winbox" { };
    openFirewall = lib.mkOption {
      description = "Whether to open the firewall for MikroTik neighbor discovery. Only applies on Linux.";
      default = false;
      type = lib.types.bool;
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      cfg.package
    ];

    programs = optionalAttrs isLinux {
      winbox = {
        inherit (cfg) package openFirewall;

        enable = true;
      };
    };

    ${namespace}.home.extraOptions = {
      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        xdg = {
          data.directories = [
            "MikroTik"
          ];
        };
      };
    };

  };

}
