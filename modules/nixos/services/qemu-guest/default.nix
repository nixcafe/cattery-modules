{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.services.qemu-guest;
in
{
  options.${namespace}.services.qemu-guest = {
    enable = lib.mkEnableOption "the QEMU guest agent";
  };

  config = lib.mkIf cfg.enable {
    services.qemuGuest.enable = true;
  };

}
