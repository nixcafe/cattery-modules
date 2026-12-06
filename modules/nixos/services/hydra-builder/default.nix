{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkOption types;

  cfg = config.${namespace}.services.hydra-builder;
  nixSecrets = config.${namespace}.nix.secrets or { };
in
{
  options.${namespace}.services.hydra-builder = {
    enable = mkEnableOption "the Hydra build agent";

    package = lib.mkPackageOption pkgs "hydra-builder" { };

    queueRunnerAddr = mkOption {
      type = types.singleLineStr;
      example = "http://hydra.example.org:50051";
      description = ''
        Address of the gRPC endpoint of the queue runner. See
        {option}`services.hydra.queueRunner.grpc` on the Hydra server.
      '';
    };

    settings = mkOption {
      type = types.attrs;
      default = { };
      example = {
        maxJobs = 4;
        systems = [ "x86_64-linux" ];
      };
      description = ''
        Builder settings written to {file}`/etc/hydra/builder.toml`. Omitted
        values use the upstream defaults, for example `systems` and
        `supportedFeatures` are read from Nix.
      '';
    };

    authorizationFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = ''
        Path to a file containing the authorization token. The token must be
        listed in {option}`services.hydra.queueRunner.settings.tokenPaths` of
        the queue runner.
      '';
    };

    mtls = mkOption {
      type = types.nullOr (
        types.submodule {
          options = {
            serverRootCaCertPath = mkOption {
              type = types.path;
              description = "Path to the root CA certificate used to verify the queue runner server.";
            };
            clientCertPath = mkOption {
              type = types.path;
              description = "Path to the client certificate used to authenticate to the queue runner.";
            };
            clientKeyPath = mkOption {
              type = types.path;
              description = "Path to the private key for the client certificate.";
            };
            domainName = mkOption {
              type = types.singleLineStr;
              description = "TLS server name verified against the queue runner certificate.";
            };
          };
        }
      );
      default = null;
      description = "mTLS certificates and key used to authenticate to the queue runner.";
    };

    extraOptions = mkOption {
      type = types.attrs;
      default = { };
      description = "Additional options merged into `services.hydra-builder`.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.hydra-builder.serviceConfig.SupplementaryGroups =
      lib.mkIf ((nixSecrets.enable or false) && nixSecrets.group != null && nixSecrets.group != "wheel")
        [
          nixSecrets.group
        ];

    services.hydra-builder = lib.mkMerge [
      {
        enable = true;
        inherit (cfg)
          package
          queueRunnerAddr
          authorizationFile
          mtls
          settings
          ;
      }
      cfg.extraOptions
    ];
  };
}
