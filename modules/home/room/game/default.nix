{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.game;
in
{
  options.${namespace}.room.game = {
    enable = lib.mkEnableOption "the game room";
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.basis = mkDefaultEnabled;

      apps = {
        vscode = mkDefaultEnabled;
        zed-editor = mkDefaultEnabled;
        instant-messengers = mkDefaultEnabled;
        game = mkDefaultEnabled; # Linux only
        iina = mkDefaultEnabled; # Darwin only
      };
      cli-apps = {
        video = {
          visual = mkDefaultEnabled;
          youtube = mkDefaultEnabled;
        };
      };
    };
  };
}
