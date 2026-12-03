{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.network.wireless;
in
{
  options.${namespace}.system.network.wireless = {
    enable = lib.mkEnableOption "wireless networking through iwd";
  };

  config = lib.mkIf cfg.enable {
    networking = {
      wireless.iwd.enable = true;
      networkmanager = {
        wifi.backend = "iwd";
      };
    };
  };

}
