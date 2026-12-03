{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.serverless;
in
{
  options.${namespace}.cli-apps.operations.serverless = {
    enable = lib.mkEnableOption "serverless and workload scheduling tools";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      # OpenFaaS
      faas-cli
      # Knative and Knative Functions
      kn
      func
      # Fission
      fission
      # General workload scheduler
      nomad
    ];

    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      # OpenFaaS CLI gateway credentials and plugins.
      directories = [
        ".openfaas"
      ];
    };
  };
}
