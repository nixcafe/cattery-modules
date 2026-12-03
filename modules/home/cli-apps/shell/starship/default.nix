{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (config.${namespace}.user) settings;

  cfg = config.${namespace}.cli-apps.shell.starship;
in
{
  options.${namespace}.cli-apps.shell.starship = with types; {
    enable = lib.mkEnableOption "the Starship prompt";
    settings = mkOption {
      type = attrs;
      default = settings.starship.settings or { };
      description = "Settings assigned to {option}`programs.starship.settings`.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs = {
      starship = {
        inherit (cfg) settings;
        enable = true;
      };
    };
  };

}
