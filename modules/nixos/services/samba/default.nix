{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types optionalAttrs;

  cfg = config.${namespace}.services.samba;
in
{
  options.${namespace}.services.samba = with types; {
    enable = lib.mkEnableOption "the Samba server";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the Samba ports (TCP 139 and 445) in the firewall.";
    };
    useWizard = mkOption {
      type = bool;
      default = false;
      description = "Whether to install {option}`configFile.settingsPath` from the secrets instead of using {option}`settings`.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/samba/smb.conf";
        description = "Path to the Samba configuration file.";
      };
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = "Samba settings assigned to {option}`services.samba.settings`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.samba`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.samba = lib.mkMerge [
      (
        {
          enable = true;
          inherit (cfg) openFirewall;
        }
        // optionalAttrs (!cfg.useWizard) {
          inherit (cfg) settings;
        }
      )
      cfg.extraOptions
    ];

    ${namespace}.system.impermanence = lib.mkIf (!cfg.useWizard && cfg.persistence) {
      directories = [
        "/etc/samba"
      ];
    };
  };
}
