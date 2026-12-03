{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.cloud-init;
in
{
  options.${namespace}.services.cloud-init = with types; {
    enable = lib.mkEnableOption "cloud-init";
    network.enable = lib.mkEnableOption "network configuration by cloud-init";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.cloud-init`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.cloud-init = lib.mkMerge [
      {
        enable = true;
        network.enable = cfg.network.enable;
      }
      cfg.extraOptions
    ];
  };
}
