{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types concatMapAttrs;

  cfg = config.${namespace}.system.network.bridges;

  bridgeType = types.submodule {
    options = with types; {
      interfaces = mkOption {
        example = [
          "eth0"
          "eth1"
        ];
        type = listOf str;
        description = "Physical interfaces connected by the bridge.";
      };
      rstp = mkOption {
        default = false;
        type = bool;
        description = "Whether to enable RSTP on the bridge.";
      };
      ipv4 = mkOption {
        default = { };
        type = attrs;
        description = "IPv4 configuration of the bridge, as in {option}`networking.interfaces.<name>.ipv4`.";
      };
      ipv6 = mkOption {
        default = { };
        type = attrs;
        description = "IPv6 configuration of the bridge, as in {option}`networking.interfaces.<name>.ipv6`.";
      };
      useDHCP = mkOption {
        type = types.nullOr types.bool;
        default = null;
        description = ''
          Whether to configure the bridge with DHCP, as in
          {option}`networking.interfaces.<name>.useDHCP`.
        '';
      };
    };
  };
in
{
  options.${namespace}.system.network.bridges = mkOption {
    type = types.attrsOf bridgeType;
    default = { };
    description = "Network bridges, keyed by bridge name.";
  };

  config = {
    networking = {
      bridges = concatMapAttrs (name: bridge: {
        ${name} = {
          inherit (bridge) interfaces rstp;
        };
      }) cfg;
      interfaces = concatMapAttrs (name: bridge: {
        ${name} = {
          inherit (bridge) ipv4 ipv6 useDHCP;
        };
      }) cfg;
    };
  };
}
