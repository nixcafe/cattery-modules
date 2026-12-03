{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;

  cfg = config.${namespace}.apps.graphics;
in
{
  options.${namespace}.apps.graphics = {
    enable = lib.mkEnableOption "graphics applications";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf (cfg.enable && isLinux) {
    home.packages = with pkgs; [
      gimp
      inkscape-with-extensions
      nomacs
      imv
      krita
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg = {
        data.directories = [
          "krita"
          "nomacs"
        ];
        config = {
          files = [
            "kritarc"
          ];
          directories = [
            "GIMP"
            "nomacs"
            "inkscape"
          ];
        };
      };
    };
  };

}
