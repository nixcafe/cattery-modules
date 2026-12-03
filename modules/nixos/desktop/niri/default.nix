{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.desktop.niri;
in
{
  options.${namespace}.desktop.niri = {
    enable = lib.mkEnableOption "the niri compositor";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      desktop.addons.xdg-portal = mkDefaultEnabled;
    };

    programs.niri.enable = true;
  };
}
