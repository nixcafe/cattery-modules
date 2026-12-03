{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.wsl;
in
{
  options.${namespace}.room.desktop.wsl = {
    enable = lib.mkEnableOption "the desktop WSL room";
  };

  config = lib.mkIf cfg.enable {

    ${namespace} = {
      room.desktop.basis = mkDefaultEnabled;

      system = {
        wsl = mkDefaultEnabled;
      };
    };

    # Passwordless sudo for wheel users
    security.sudo.wheelNeedsPassword = false;
  };
}
