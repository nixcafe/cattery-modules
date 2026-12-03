{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.server-mini;
in
{
  options.${namespace}.room.server-mini = {
    enable = lib.mkEnableOption "the server-mini room";
    qemu-guest = {
      enable = lib.mkEnableOption "the QEMU guest agent";
    };
    cloud-init = {
      enable = lib.mkEnableOption "cloud-init";
      network.enable = lib.mkEnableOption "network configuration by cloud-init";
    };
  };

  config = lib.mkIf cfg.enable {
    ${namespace} = {
      room.basis = mkDefaultEnabled;

      services = {
        inherit (cfg) cloud-init qemu-guest;

        acme = mkDefaultEnabled;
      };
    };
  };
}
