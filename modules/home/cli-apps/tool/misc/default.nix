{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.misc;
in
{
  options.${namespace}.cli-apps.tool.misc = {
    enable = lib.mkEnableOption "persistence of miscellaneous tool caches";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.cache.directories = [
        "pre-commit"
      ];
    };
  };

}
