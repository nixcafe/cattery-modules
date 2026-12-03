{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkDefault;
  inherit (lib.${namespace}.module) mkDefaultEnabled;

  cfg = config.${namespace}.room.server;
in
{
  options.${namespace}.room.server = {
    enable = lib.mkEnableOption "the server room";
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
      room.server-mini = {
        enable = mkDefault true;
        inherit (cfg) qemu-guest cloud-init;
      };
    };
  };
}
