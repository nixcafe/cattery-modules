{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.desktop.plasma;
in
{
  options.${namespace}.desktop.plasma = {
    enable = lib.mkEnableOption "the KDE Plasma desktop";
    useConnect = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to enable KDE Connect.";
    };
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      desktop.addons.xdg-portal = mkDefaultEnabled;

      home.extraOptions = {
        home.packages = with pkgs; [
          kdePackages.kwallet
        ];

        ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
          xdg.data.directories = [ "kwalletd" ];
        };
      };
    };

    programs.kdeconnect.enable = cfg.useConnect;

    # SDDM as the login manager
    services.displayManager.sddm = {
      enable = true;
      autoNumlock = true;
      wayland.enable = true;
    };

    services.desktopManager.plasma6.enable = true;
  };

}
