{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.desktop.basis;
in
{
  options.${namespace}.room.desktop.basis = {
    enable = lib.mkEnableOption "the desktop basis room";
  };

  config = lib.mkIf cfg.enable {
    home.packages = lib.optionals isLinux [ pkgs.wl-clipboard ];

    ${namespace} = {
      room.general = mkDefaultEnabled;

      # Linux only
      apps = {
        graphics = mkDefaultEnabled;
        useful = mkDefaultEnabled;
      };
      desktop = {
        xdg = mkDefaultEnabled;
      };
    };
  };
}
