{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.desktop.addons.chromium-support;
in
{
  options.${namespace}.desktop.addons.chromium-support = {
    enable = lib.mkEnableOption "Ozone Wayland support in Chromium and Electron apps";
  };

  config = lib.mkIf cfg.enable {
    environment.sessionVariables = {
      NIXOS_OZONE_WL = "1";
    };
  };

}
