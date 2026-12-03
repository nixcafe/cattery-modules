{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.target;
in
{
  options.${namespace}.services.target = with types; {
    enable = lib.mkEnableOption "the LIO iSCSI target";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the iSCSI port (TCP 3260) in the firewall.";
    };
    useWizard = mkOption {
      type = bool;
      default = false;
      description = "Whether to install {option}`configFile.settingsPath` from the secrets.";
    };
    configFile = {
      enable = lib.mkEnableOption "the LIO configuration file";
      settingsPath = mkOption {
        type = path;
        default = "/etc/target/saveconfig.json";
        description = "Path to the LIO target configuration file.";
      };
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.target`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.target = lib.mkMerge [
      {
        enable = true;
      }
      cfg.extraOptions
    ];

    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [ 3260 ];
    };

    ${namespace}.system.impermanence = lib.mkIf (!cfg.useWizard && cfg.persistence) {
      directories = [
        "/etc/target"
      ];
    };
  };
}
