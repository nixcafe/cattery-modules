{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.fcitx5;
in
{
  options.${namespace}.system.fcitx5 = {
    enable = lib.mkEnableOption "the Fcitx5 input method";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    i18n.inputMethod = {
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons = with pkgs; [
          fcitx5-rime
          fcitx5-gtk
          kdePackages.fcitx5-configtool
          kdePackages.fcitx5-chinese-addons
        ];
      };
    };

    ${namespace}.home.extraOptions = {
      home.packages = with pkgs; [
        rime-cli
      ];

      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        xdg = {
          config.directories = [
            "fcitx5"
          ];
          data.directories = [
            "fcitx5"
          ];
        };
      };
    };
  };

}
