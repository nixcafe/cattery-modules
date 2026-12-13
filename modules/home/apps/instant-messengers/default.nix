{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.apps.instant-messengers;
in
{
  options.${namespace}.apps.instant-messengers = {
    enable = lib.mkEnableOption "instant messaging applications";
    mimeApps.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to register Vesktop as the default handler for Discord links.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      home.packages = with pkgs; [
        telegram-desktop
        vesktop # replace discord
      ];

      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        xdg.data.directories = [
          "TelegramDesktop"
        ];
        xdg.config.directories = [
          "vesktop"
        ];
      };
    })

    (lib.mkIf (cfg.enable && pkgs.stdenv.hostPlatform.isLinux) {
      home.packages = with pkgs; [
        signal-desktop
        element-desktop
        feishu
      ];

      xdg.mimeApps.defaultApplications = lib.mkIf cfg.mimeApps.enable {
        "x-scheme-handler/discord" = lib.mkDefault [ "vesktop.desktop" ];
      };

      ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
        directories = [
          # feishu
          ".bytertc"
        ];
        xdg = {
          cache.directories = [
            # feishu
            "LarkShell"
          ];
          config.directories = [
            "Signal"
            "Element"
            # feishu
            "bytertc"
            "LarkShell"
          ];
        };
      };
    })
  ];
}
