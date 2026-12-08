{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.dev;
in
{
  options.${namespace}.room.desktop.dev = {
    enable = lib.mkEnableOption "the desktop dev room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.desktop.general = mkDefaultEnabled;

      apps = {
        showmethekey = mkDefaultEnabled;
        yubikey = mkDefaultEnabled;
      };

      services = {
        docker = mkDefaultEnabled;
        vscode-server = mkDefaultEnabled;
      };

      system.boot.binfmt = mkDefaultEnabled;
    };

    # Passwordless sudo for wheel users
    security.sudo.wheelNeedsPassword = false;
  };
}
