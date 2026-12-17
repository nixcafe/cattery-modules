{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.brew;
in
{
  options.${namespace}.brew = with types; {
    enable = lib.mkEnableOption "Homebrew";
    taps = mkOption {
      type = listOf str;
      default = [ ];
      example = [ "apple/apple" ];
      description = "Homebrew taps to add.";
    };
    brews = mkOption {
      type = listOf str;
      default = [ ];
      description = "Homebrew formulae to install.";
    };
    casks = mkOption {
      type = listOf str;
      default = [ ];
      description = "Homebrew casks to install.";
    };
    masApps = mkOption {
      type = attrsOf ints.positive;
      default = { };
      example = {
        Xcode = 497799835;
      };
      description = "Mac App Store applications to install, mapped from name to app ID.";
    };
    cleanup = mkOption {
      type = enum [
        "none"
        "check"
        "uninstall"
        "zap"
      ];
      default = "none";
      description = ''
        What happens to Homebrew packages that are not declared during
        activation. Assigned to {option}`homebrew.onActivation.cleanup`.
      '';
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `homebrew`.";
    };
  };

  config = lib.mkIf cfg.enable {
    homebrew = lib.mkMerge [
      {
        inherit (cfg)
          taps
          brews
          casks
          masApps
          ;
        enable = true;
        onActivation = {
          inherit (cfg) cleanup;
          autoUpdate = lib.mkDefault true;
          upgrade = lib.mkDefault true;
        };
      }
      cfg.extraOptions
    ];

    environment = {
      systemPath = [
        "${config.homebrew.prefix}/bin"
      ];
      variables = {
        BREW_HOME = config.homebrew.prefix;
      };
    };
  };
}
