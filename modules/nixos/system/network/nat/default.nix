{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.system.network.nat;
in
{
  options.${namespace}.system.network.nat = with types; {
    enable = lib.mkEnableOption "NAT";
    enableIPv6 = mkOption {
      type = bool;
      # IPv6 connectivity for containers
      default = true;
      description = "Whether to enable IPv6 NAT.";
    };
    internalInterfaces = mkOption {
      type = listOf str;
      default = [ "ve-+" ];
      example = [
        "eth0"
        "ve-+"
      ];
      description = ''
        Interfaces whose packets to the external interface are rewritten.
      '';
    };
    externalInterface = mkOption {
      type = nullOr str;
      default = null;
      example = "eth1";
      description = "Name of the external network interface.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.nat = {
      inherit (cfg)
        enable
        internalInterfaces
        externalInterface
        enableIPv6
        ;
    };
  };
}
