{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.netdata;
in
{
  options.${namespace}.services.netdata = with types; {
    enable = lib.mkEnableOption "Netdata monitoring";
    config = mkOption {
      type = attrs;
      default = { };
      description = "Netdata configuration assigned to {option}`services.netdata.config`.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.netdata`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.netdata = lib.mkMerge [
      {
        enable = true;
        inherit (cfg) config;
      }
      cfg.extraOptions
    ];
  };
}
