{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.tool.network;
in
{
  options.${namespace}.cli-apps.tool.network = {
    enable = lib.mkEnableOption "network tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      inetutils # telnet, ping
    ];
  };

}
