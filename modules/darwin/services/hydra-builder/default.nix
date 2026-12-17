{
  config,
  lib,
  namespace,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.${namespace}.services.hydra-builder;
  format = pkgs.formats.toml { };
  builderArgs = [
    (lib.getExe cfg.package)
    "--gateway-endpoint"
    cfg.queueRunnerAddr
    "--config-path"
    "/etc/hydra/builder.toml"
  ]
  ++ lib.optionals (cfg.authorizationFile != null) [
    "--authorization-file"
    (toString cfg.authorizationFile)
  ]
  ++ lib.optionals (cfg.mtls != null) [
    "--server-root-ca-cert-path"
    (toString cfg.mtls.serverRootCaCertPath)
    "--client-cert-path"
    (toString cfg.mtls.clientCertPath)
    "--client-key-path"
    (toString cfg.mtls.clientKeyPath)
    "--domain-name"
    cfg.mtls.domainName
  ];
in
{
  options.${namespace}.services.hydra-builder = {
    enable = lib.mkEnableOption "the Hydra build agent";

    package = lib.mkPackageOption pkgs "hydra-builder" { };

    queueRunnerAddr = mkOption {
      type = types.singleLineStr;
      example = "http://hydra.example.org:50051";
      description = ''
        Address of the gRPC endpoint of the queue runner.
      '';
    };

    settings = mkOption {
      type = types.attrs;
      default = { };
      example = {
        maxJobs = 1;
        buildCores = 4;
        load1Threshold = 4.0;
      };
      description = ''
        Builder settings written to {file}`/etc/hydra/builder.toml`.
      '';
    };

    authorizationFile = mkOption {
      type = types.nullOr types.path;
      default = null;
      description = ''
        Path to a file containing the authorization token.
      '';
    };

    mtls = mkOption {
      default = null;
      description = "mTLS certificates and key used to authenticate against the queue runner.";
      type = types.nullOr (
        types.submodule {
          options = {
            serverRootCaCertPath = mkOption {
              type = types.path;
              description = "Path to the server root CA certificate.";
            };
            clientCertPath = mkOption {
              type = types.path;
              description = "Path to the client certificate.";
            };
            clientKeyPath = mkOption {
              type = types.path;
              description = "Path to the client private key.";
            };
            domainName = mkOption {
              type = types.singleLineStr;
              description = "TLS server name verified against the queue runner certificate.";
            };
          };
        }
      );
    };

    nice = mkOption {
      type = types.nullOr types.int;
      default = 15;
      description = "Process nice value for the launchd daemon (higher means lower CPU priority).";
    };

    lowPriorityIO = mkOption {
      type = types.bool;
      default = true;
      description = "Whether launchd throttles disk I/O for the Hydra build agent.";
    };

    processType = mkOption {
      type = types.enum [
        "Background"
        "Standard"
        "Adaptive"
        "Interactive"
      ];
      default = "Background";
      description = "macOS launchd ProcessType scheduling class for the Hydra build agent.";
    };

    extraOptions = mkOption {
      type = types.attrs;
      default = { };
      description = "Additional launchd serviceConfig attributes merged into `launchd.daemons.hydra-builder`.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.etc."hydra/builder.toml".source = format.generate "builder.toml" (
      lib.filterAttrsRecursive (_: v: v != null) cfg.settings
    );

    system.activationScripts.launchd.text = lib.mkBefore ''
      ${pkgs.coreutils}/bin/install -d -m 0750 -o root -g wheel /var/lib/hydra-builder
    '';

    launchd.daemons.hydra-builder = {
      serviceConfig = lib.mkMerge [
        {
          ProgramArguments = [
            "/bin/sh"
            "-c"
            "/bin/wait4path /nix/store && exec ${lib.escapeShellArgs builderArgs}"
          ];
          EnvironmentVariables = {
            NIX_REMOTE = "daemon";
            RUST_BACKTRACE = "1";
            HOME = "/var/lib/hydra-builder";
            HYDRA_PROGRAM_NIX = lib.getExe' config.nix.package "nix";
          };
          WorkingDirectory = "/var/lib/hydra-builder";
          KeepAlive = true;
          RunAtLoad = true;
          ThrottleInterval = 10;
          LowPriorityIO = cfg.lowPriorityIO;
          ProcessType = cfg.processType;
          StandardOutPath = "/var/log/hydra-builder.log";
          StandardErrorPath = "/var/log/hydra-builder.log";
        }
        (lib.mkIf (cfg.nice != null) {
          Nice = cfg.nice;
        })
        cfg.extraOptions
      ];
    };
  };
}
