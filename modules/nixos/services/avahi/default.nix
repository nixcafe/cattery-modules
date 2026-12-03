{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.avahi;
in
{
  options.${namespace}.services.avahi = with types; {
    enable = lib.mkEnableOption "Avahi mDNS";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the mDNS port (UDP 5353) in the firewall.";
    };
    publish = {
      enable = mkOption {
        type = bool;
        default = true;
        description = "Whether to publish local services through Avahi.";
      };
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.avahi`.";
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        services.avahi = lib.mkMerge [
          {
            enable = true;
            inherit (cfg) openFirewall;
          }
          cfg.extraOptions
        ];
      }
      {
        services.avahi.settings.publish.disable-publishing = lib.mkDefault (!cfg.publish.enable);
      }
    ]
  );
}
