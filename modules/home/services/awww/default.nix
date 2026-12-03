{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  mkScript =
    name: file:
    pkgs.writeShellApplication {
      inherit name;

      runtimeInputs = with pkgs; [
        bash
        coreutils
        findutils
        awww
      ];

      text = builtins.readFile file;
    };

  scripts = {
    randomize = mkScript "awww-randomize" ./scripts/randomize.sh;
    randomize-multi = mkScript "awww-randomize-multi" ./scripts/randomize_multi.sh;
  };

  cfg = config.${namespace}.services.awww;
in
{
  options.${namespace}.services.awww = {
    enable = lib.mkEnableOption "the awww wallpaper daemon";
    mode = mkOption {
      type = types.enum [
        "randomize"
        "randomize-multi"
      ];
      default = "randomize-multi";
      description = "Rotation script to run.";
    };
    wallpaperDir = mkOption {
      type = types.str;
      default = "${config.home.homeDirectory}/Pictures/Wallpapers";
      description = "Absolute path to the wallpaper directory.";
    };
    interval = mkOption {
      type = types.str;
      default = "300";
      description = "Rotation interval in seconds.";
    };
    resizeType = mkOption {
      type = types.enum [
        "no"
        "crop"
        "fit"
        "stretch"
      ];
      default = "crop";
      description = "How wallpapers are resized to fit the output.";
    };
    transition = mkOption {
      type = types.submodule {
        options = {
          type = mkOption {
            type = types.str;
            default = "simple";
            description = ''
              Transition type passed to awww. One of `none`, `simple`, `fade`,
              `left`, `right`, `top`, `bottom`, `wipe`, `wave`, `grow`,
              `center`, `any`, `outer` or `random`.
            '';
          };

          fps = mkOption {
            type = types.int;
            default = 30;
            description = "Frame rate of the transition.";
          };

          step = mkOption {
            type = types.int;
            default = 90;
            description = "How fast the transition approaches the new image.";
          };

          duration = mkOption {
            type = types.nullOr types.int;
            default = null;
            description = ''
              Transition duration in seconds, or `null` for the awww default.
              Ignored by the `simple` transition.
            '';
          };

          angle = mkOption {
            type = types.nullOr types.int;
            default = null;
            description = "Angle of `wipe` and `wave` transitions, or `null` for the awww default.";
          };

          pos = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = ''
              Position of `grow` and `outer` transitions, such as `center`,
              `top-left` or `0.5,0.5`.
            '';
          };

          bezier = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Bezier curve of `fade` transitions, such as `0.4,0,0.2,1`.";
          };

          wave = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Wave size of `wave` transitions, such as `20,20`.";
          };

          invertY = mkOption {
            type = types.bool;
            default = false;
            description = "Whether to invert the Y axis of the transition position.";
          };
        };
      };
      default = { };
      description = "Transition settings for wallpaper changes.";
    };
    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "--no-cache"
        "--layer"
        "bottom"
      ];
      description = "Arguments passed to {command}`awww-daemon`. See `awww-daemon --help`.";
    };
    extraOptions = mkOption {
      type = types.attrs;
      default = { };
      description = "Additional options merged into `services.awww`.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    services.awww = lib.mkMerge [
      {
        inherit (cfg) extraArgs;

        enable = true;
      }
      cfg.extraOptions
    ];

    systemd.user.services.awww-loop = {
      Unit = {
        Description = "Awww Wallpaper Auto-Rotation Service (${cfg.mode} mode)";
        After = [
          "graphical-session.target"
          "awww.service"
        ];
        Requires = [ "awww.service" ];
        PartOf = [ "graphical-session.target" ];
      };

      Service = {
        Type = "simple";

        Environment = [
          "WALLPAPER_DIR=${cfg.wallpaperDir}"
          "INTERVAL=${cfg.interval}"
          "RESIZE_TYPE=${cfg.resizeType}"

          "AWWW_TRANSITION=${cfg.transition.type}"
          "AWWW_TRANSITION_FPS=${toString cfg.transition.fps}"
          "AWWW_TRANSITION_STEP=${toString cfg.transition.step}"
        ]
        ++ lib.optional (
          cfg.transition.duration != null
        ) "AWWW_TRANSITION_DURATION=${toString cfg.transition.duration}"
        ++ lib.optional (
          cfg.transition.angle != null
        ) "AWWW_TRANSITION_ANGLE=${toString cfg.transition.angle}"
        ++ lib.optional (cfg.transition.pos != null) "AWWW_TRANSITION_POS=${cfg.transition.pos}"
        ++ lib.optional (cfg.transition.bezier != null) "AWWW_TRANSITION_BEZIER=${cfg.transition.bezier}"
        ++ lib.optional (cfg.transition.wave != null) "AWWW_TRANSITION_WAVE=${cfg.transition.wave}"
        ++ lib.optional cfg.transition.invertY "INVERT_Y=1";

        ExecStart = lib.getExe scripts.${cfg.mode};
        Restart = "on-failure";
        RestartSec = 3;
      };

      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
