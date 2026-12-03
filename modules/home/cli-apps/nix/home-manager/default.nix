{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.nix.home-manager;
in
{
  options.${namespace}.cli-apps.nix.home-manager = {
    enable = lib.mkEnableOption "the home-manager command";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs = {
      home-manager.enable = true;
    };

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        cache.directories = [ "nix" ];
        data.directories = [ "nix" ];
        state.directories = [ "nix" ];
      };
    };
  };

}
