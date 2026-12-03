{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.cli-apps.tool.gh;
in
{
  options.${namespace}.cli-apps.tool.gh = with types; {
    enable = lib.mkEnableOption "the GitHub CLI";
    settings = mkOption {
      type = attrs;
      default = { };
      description = "Settings assigned to {option}`programs.gh.settings`.";
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `programs.gh`.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.gh = lib.mkMerge [
      {
        inherit (cfg) settings;

        enable = true;
      }
      cfg.extraOptions
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.files = [
        "gh/hosts.yml"
      ];
      xdg.cache.directories = [ "gh" ];
    };
  };

}
