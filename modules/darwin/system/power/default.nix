{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.system.power;

  # Same type as the `power.sleep.*` options of nix-darwin.
  sleepType = types.nullOr (types.either types.ints.positive (types.enum [ "never" ]));

  nonNull = lib.filterAttrs (_: v: v != null);
in
{
  options.${namespace}.system.power = {
    enable = lib.mkEnableOption "the power management settings";
    keepAwake = {
      enable = lib.mkEnableOption "the caffeinate daemon";
      flags = mkOption {
        type = types.listOf types.str;
        default = [
          "-d"
          "-i"
          "-m"
          "-s"
        ];
        description = "Arguments passed to {command}`caffeinate`.";
      };
    };
    restartAfterPowerFailure = mkOption {
      type = types.nullOr types.bool;
      default = null;
      description = ''
        Whether to restart the computer after a power failure, or `null` to
        leave the setting unchanged.
      '';
    };
    restartAfterFreeze = mkOption {
      type = types.nullOr types.bool;
      default = null;
      description = ''
        Whether to restart the computer after a system freeze, or `null` to
        leave the setting unchanged.
      '';
    };
    sleep = {
      computer = mkOption {
        type = sleepType;
        default = null;
        example = "never";
        description = ''
          Idle time in minutes until the computer sleeps, `"never"` to disable
          computer sleep, or `null` to leave the setting unchanged.
        '';
      };
      display = mkOption {
        type = sleepType;
        default = null;
        example = 10;
        description = ''
          Idle time in minutes until the displays sleep, `"never"` to disable
          display sleep, or `null` to leave the setting unchanged.
        '';
      };
      harddisk = mkOption {
        type = sleepType;
        default = null;
        example = "never";
        description = ''
          Idle time in minutes until the hard disks sleep, `"never"` to disable
          hard disk sleep, or `null` to leave the setting unchanged.
        '';
      };
      allowSleepByPowerButton = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = ''
          Whether the power button can sleep the computer, or `null` to leave
          the setting unchanged.
        '';
      };
    };
    extraOptions = mkOption {
      type = types.attrs;
      default = { };
      description = "Additional options merged into `power`.";
    };
  };

  config = lib.mkIf cfg.enable {
    launchd.daemons.keepawake = lib.mkIf cfg.keepAwake.enable {
      serviceConfig = {
        ProgramArguments = [ "/usr/bin/caffeinate" ] ++ cfg.keepAwake.flags;
        RunAtLoad = true;
        KeepAlive = true;
      };
    };

    system.defaults.CustomUserPreferences = lib.mkIf (
      cfg.keepAwake.enable || config.power.sleep.display == "never"
    ) { "com.apple.screensaver".idleTime = lib.mkDefault 0; };

    # Only set values are passed on, so `extraOptions` can still define the rest.
    power = lib.mkMerge [
      (nonNull {
        inherit (cfg) restartAfterPowerFailure restartAfterFreeze;
      })
      { sleep = nonNull cfg.sleep; }
      cfg.extraOptions
    ];
  };
}
