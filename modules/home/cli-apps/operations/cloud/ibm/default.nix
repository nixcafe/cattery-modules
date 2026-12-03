{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.cloud.ibm;
in
{
  options.${namespace}.cli-apps.operations.cloud.ibm = {
    enable = lib.mkEnableOption "the IBM Cloud CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      ibmcloud-cli
    ];

    # The IBM Cloud CLI stores session metadata in ~/.bluemix by default.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".bluemix"
      ];
    };
  };
}
