{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.sanoid;
in
{
  options.${namespace}.services.sanoid = with types; {
    enable = lib.mkEnableOption "ZFS snapshots with sanoid";
    useWizard = mkOption {
      type = bool;
      default = false;
      description = "Whether to install {option}`configFile.settingsPath` from the secrets.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/sanoid/sanoid.conf";
        description = "Path to the Sanoid configuration file.";
      };
    };
    templates = mkOption {
      type = attrs;
      default = { };
      description = "Snapshot templates assigned to {option}`services.sanoid.templates`.";
    };
    datasets = mkOption {
      type = attrs;
      default = { };
      description = "Datasets assigned to {option}`services.sanoid.datasets`.";
    };
    interval = mkOption {
      type = str;
      default = "hourly";
      example = "daily";
      description = "Interval at which sanoid runs, in {manpage}`systemd.time(7)` format.";
    };
    extraArgs = mkOption {
      type = listOf str;
      default = [ ];
      example = [
        "--verbose"
        "--debug"
      ];
      description = "Extra arguments passed to sanoid.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.sanoid`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.sanoid = lib.mkMerge [
      {
        enable = true;
        inherit (cfg)
          interval
          extraArgs
          templates
          datasets
          ;
      }
      cfg.extraOptions
    ];

    ${namespace}.system.impermanence = lib.mkIf (!cfg.useWizard && cfg.persistence) {
      directories = [
        "/etc/sanoid"
      ];
    };
  };
}
