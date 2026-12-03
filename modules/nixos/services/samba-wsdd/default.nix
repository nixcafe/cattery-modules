{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.samba-wsdd;
in
{
  options.${namespace}.services.samba-wsdd = with types; {
    enable = lib.mkEnableOption "WS-Discovery for Samba";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the WS-Discovery ports (TCP 5357 and UDP 3702) in the firewall.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.samba-wsdd`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.samba-wsdd = lib.mkMerge [
      {
        enable = true;
        inherit (cfg) openFirewall;
      }
      cfg.extraOptions
    ];
  };
}
