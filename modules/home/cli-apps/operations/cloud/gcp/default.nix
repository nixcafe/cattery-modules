{
  config,
  pkgs,
  lib,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.cli-apps.operations.cloud.gcp;
in
{
  options.${namespace}.cli-apps.operations.cloud.gcp = {
    enable = lib.mkEnableOption "the Google Cloud SDK";
    persistence = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to persist the state of this module with impermanence.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = with pkgs; [
      google-cloud-sdk
    ];

    # gcloud, gsutil, and bq configuration and credentials.
    ${namespace}.system.impermanence = lib.mkIf cfg.persistence {
      xdg.config.directories = [
        "gcloud"
      ];
    };
  };
}
