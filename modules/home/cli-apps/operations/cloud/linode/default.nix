{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.cloud.linode;
in
{
  options.${namespace}.cli-apps.operations.cloud.linode = {
    enable = lib.mkEnableOption "the Linode CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      linode-cli
    ];

    # linode-cli stores profiles and API tokens in ~/.config/linode-cli.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.files = [
        "linode-cli"
      ];
    };
  };
}
