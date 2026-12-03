{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.server;
in
{
  options.${namespace}.room.server = {
    enable = lib.mkEnableOption "the server room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.general = mkDefaultEnabled;
      room.server-mini = mkDefaultEnabled;

      cli-apps = {
        tool = {
          acme-sh = mkDefaultEnabled;
        };
      };
    };
  };
}
