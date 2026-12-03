{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.cloud.azure;
in
{
  options.${namespace}.cli-apps.operations.cloud.azure = {
    enable = lib.mkEnableOption "the Azure CLI";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      azure-cli
    ];

    # Azure CLI profiles, tokens, and configuration.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      directories = [
        ".azure"
      ];
    };
  };
}
