{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.cloud.openstack;
in
{
  options.${namespace}.cli-apps.operations.cloud.openstack = {
    enable = lib.mkEnableOption "the OpenStack client";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      openstackclient
    ];

    # OpenStack clouds.yaml, secure.yaml, and cached tokens.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.directories = [
        "openstack"
      ];
    };
  };
}
