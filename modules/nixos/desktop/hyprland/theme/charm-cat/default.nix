{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkDefault;

  cfg = config.${namespace}.desktop.hyprland.theme.charm-cat;
in
{
  options.${namespace}.desktop.hyprland.theme.charm-cat = {
    enable = lib.mkEnableOption "the charm-cat Hyprland theme";
    greetd = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to use greetd as the login manager.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # greetd as the login manager
    services.greetd = lib.mkIf cfg.greetd.enable {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd start-hyprland";
          user = "greeter";
        };
      };
    };

    # PAM service used by hyprlock
    security.pam.services.hyprlock = { };

    ${namespace}.desktop.hyprland = {
      enable = mkDefault true;
    };
  };
}
