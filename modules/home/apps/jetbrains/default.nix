{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.jetbrains;
in
{
  options.${namespace}.apps.jetbrains = {
    enable = lib.mkEnableOption "JetBrains IDEs and Android Studio";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      home.packages = with pkgs; [
        webstorm
        rust-rover
        ruby-mine
        rider
        pycharm
        phpstorm
        intellij-idea
        goland
        dataspell
        datagrip
        clion
      ];

      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        xdg = {
          cache.directories = [
            "JetBrains"
          ];
          data.directories = [
            "JetBrains"
          ];
          config.directories = [
            "JetBrains"
          ];
        };
        directories = [ ".java/.userPrefs/jetbrains" ];
      };
    })

    (lib.mkIf (cfg.enable && pkgs.stdenv.hostPlatform.isLinux) {
      home.packages = with pkgs; [
        jetbrains-toolbox
        android-studio
      ];

      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        directories = [
          ".android"
        ];
        xdg.data.directories = [
          "Google"
        ];
        xdg.config.directories = [
          "Google"
        ];
      };
    })
  ];
}
