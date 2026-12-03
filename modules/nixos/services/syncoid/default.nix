{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.syncoid;
in
{
  options.${namespace}.services.syncoid = with types; {
    enable = lib.mkEnableOption "ZFS replication with syncoid";

    interval = mkOption {
      type = either str (listOf str);
      default = "hourly";
      example = "*-*-* *:15:00";
      description = ''
        Interval at which syncoid runs, in {manpage}`systemd.time(7)` format.
        An empty list disables automatic runs.
      '';
    };

    commands = mkOption {
      type = attrs;
      default = { };
      example = lib.literalExpression ''
        {
          "pool/test".target = "root@target:pool/test";
        }
      '';
      description = ''
        Replication commands assigned to {option}`services.syncoid.commands`,
        keyed by source dataset.
      '';
    };

    commonArgs = mkOption {
      type = listOf str;
      default = [ ];
      example = [ "--no-sync-snap" ];
      description = "Arguments added to every syncoid command.";
    };

    sshKey = mkOption {
      type = nullOr (coercedTo path toString str);
      default = null;
      description = "SSH private key file used to log in to remote systems.";
    };

    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.syncoid`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.syncoid = lib.mkMerge [
      {
        enable = true;
        inherit (cfg)
          interval
          commands
          commonArgs
          sshKey
          ;
      }
      cfg.extraOptions
    ];
  };
}
