{
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.system.network;
in
{
  options.${namespace}.system.network = {
    enable = lib.mkEnableOption "NetworkManager";
  };

  config = lib.mkIf cfg.enable {
    # When systemd-networkd only manages local interfaces next to
    # NetworkManager, also set `systemd.network.wait-online.enable = false`
    # so boot does not wait for connectivity networkd never provides.
    networking.networkmanager.enable = true;
  };

}
