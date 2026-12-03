{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.game;
in
{
  options.${namespace}.room.desktop.game = {
    enable = lib.mkEnableOption "the desktop game room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.desktop.general = mkDefaultEnabled;

      apps = {
        instant-messengers = mkDefaultEnabled;
        game = mkDefaultEnabled; # Linux only
      };
    };
  };
}
