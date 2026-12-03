{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.cloud.oracle;
in
{
  options.${namespace}.cli-apps.operations.cloud.oracle = {
    enable = lib.mkEnableOption "the Oracle Cloud CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      oci-cli
    ];

    # OCI CLI config, API keys, and session data live under ~/.oci.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".oci"
      ];
    };
  };
}
