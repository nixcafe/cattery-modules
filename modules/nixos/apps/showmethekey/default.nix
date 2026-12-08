{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.showmethekey;
in
{
  options.${namespace}.apps.showmethekey = {
    enable = lib.mkEnableOption "Show Me The Key";
    package = lib.mkPackageOption pkgs "showmethekey" { };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    programs.dconf.enable = true;

    security.polkit = {
      enable = true;
      enablePkexecWrapper = lib.mkDefault true;
    };
  };
}
