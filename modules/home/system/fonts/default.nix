{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.fonts;
in
{
  options.${namespace}.system.fonts = {
    enable = lib.mkEnableOption "fontconfig";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    fonts.fontconfig.enable = true;

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.cache.directories = [ "fontconfig" ];
    };
  };

}
