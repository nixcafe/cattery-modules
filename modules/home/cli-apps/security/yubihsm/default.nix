{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.security.yubihsm;
in
{
  options.${namespace}.cli-apps.security.yubihsm = {
    enable = lib.mkEnableOption "the YubiHSM tools";
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      yubihsm-shell
      yubihsm-connector
    ];
  };

}
