{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.system.fileSystems.zfs;
in
{
  options.${namespace}.system.fileSystems.zfs = with types; {
    enable = lib.mkEnableOption "ZFS support";
    autoScrub = {
      enable = mkOption {
        type = bool;
        default = true;
        description = "Whether to scrub ZFS pools periodically.";
      };
      interval = mkOption {
        type = str;
        default = "weekly";
        description = "Interval of ZFS pool scrubs, in {manpage}`systemd.time(7)` format.";
      };
    };
    autoSnapshot = {
      enable = mkOption {
        type = bool;
        default = false;
        description = "Whether to take ZFS snapshots automatically.";
      };
    };
    trim = {
      enable = mkOption {
        type = bool;
        default = true;
        description = "Whether to TRIM ZFS pools periodically.";
      };
      interval = mkOption {
        type = str;
        default = "weekly";
        description = "Interval of ZFS pool TRIM runs, in {manpage}`systemd.time(7)` format.";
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
      description = "Additional options merged into `services.zfs`.";
    };
  };

  config = lib.mkIf cfg.enable {
    boot.supportedFilesystems = [ "zfs" ];

    services.zfs = lib.mkMerge [
      {
        autoScrub = lib.mkIf cfg.autoScrub.enable {
          inherit (cfg.autoScrub) enable interval;
        };
        autoSnapshot = lib.mkIf cfg.autoSnapshot.enable {
          enable = true;
        };
        trim = lib.mkIf cfg.trim.enable {
          inherit (cfg.trim) enable interval;
        };
      }
      cfg.extraOptions
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        "/etc/zfs"
      ];
    };
  };
}
