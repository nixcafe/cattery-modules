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
      room.basis = mkDefaultEnabled;

      system = {
        automount = mkDefaultEnabled;
        fcitx5 = mkDefaultEnabled;
        network.wireless = mkDefaultEnabled;
        peripherals = mkDefaultEnabled;

        # Shared modules
        fonts = mkDefaultEnabled;
      };

      desktop = {
        addons = {
          chromium-support = mkDefaultEnabled;
        };
      };

      # Shared modules
      cli-apps = {
        security.fido2 = mkDefaultEnabled;
      };
    };
  };
}
