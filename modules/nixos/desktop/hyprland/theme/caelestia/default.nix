{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;

  cfg = config.${namespace}.desktop.hyprland.theme.caelestia;
in
{
  options.${namespace}.desktop.hyprland.theme.caelestia = {
    enable = lib.mkEnableOption "the Caelestia Hyprland theme";
  };

  config = lib.mkIf cfg.enable {
    # SDDM as the login manager
    services.displayManager.sddm = {
      enable = true;
      autoNumlock = true;
      wayland.enable = true;
    };

    ${namespace}.desktop.hyprland = {
      enable = mkDefault true;
    };
  };
}
