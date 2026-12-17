{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.basis;
in
{
  options.${namespace}.room.desktop.basis = {
    enable = lib.mkEnableOption "the desktop basis room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.general = mkDefaultEnabled;
      brew = mkDefaultEnabled;
      system = {
        sudoTouch = mkDefaultEnabled;
        useful = mkDefaultEnabled;

        # Shared modules
        fonts = mkDefaultEnabled;
      };
    };
  };
}
