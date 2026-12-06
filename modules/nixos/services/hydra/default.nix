{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.${namespace}.services.hydra;
  nixSecrets = config.${namespace}.nix.secrets or { };
  nixAccess.serviceConfig.SupplementaryGroups = [ nixSecrets.group ];
in
{
  options.${namespace}.services.hydra = with types; {
    enable = lib.mkEnableOption "Hydra";
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the firewall for the Hydra web interface.";
    };
    hydraURL = mkOption {
      type = str;
      description = "Base URL of the Hydra web interface, used for links in emails.";
    };
    port = mkOption {
      type = port;
      default = 3000;
      description = "Port the Hydra web interface listens on.";
    };
    listenHost = mkOption {
      type = str;
      default = "*";
      example = "localhost";
      description = "Address the Hydra web interface listens on. `*` means all interfaces.";
    };
    notificationSender = mkOption {
      type = str;
      description = "Sender address of Hydra email notifications.";
    };
    smtpHost = mkOption {
      type = nullOr str;
      default = null;
      example = "localhost";
      description = "Hostname of the SMTP server used to send email.";
    };
    useSubstitutes = mkOption {
      type = bool;
      default = false;
      description = "Whether to use binary caches when building Hydra jobs.";
    };
    cacheSigningKey = {
      enable = lib.mkEnableOption "signing of the binary cache served by Hydra";
    };
    minimumDiskFree = mkOption {
      type = int;
      default = 0;
      description = "Minimum free disk space in GiB below which the queue runner stalls.";
    };
    minimumDiskFreeEvaluator = mkOption {
      type = int;
      default = 0;
      description = "Minimum free disk space in GiB below which the evaluator stalls.";
    };
    extraConfig = mkOption {
      type = lines;
      default = "";
      description = ''
        Extra lines appended to {file}`hydra.conf`. Only the Perl components
        read this file. The evaluator and the queue runner use
        {option}`evaluatorSettings` and {option}`queueRunner`.
      '';
    };
    queueRunner = mkOption {
      type = attrs;
      default = { };
      description = ''
        Options assigned to {option}`services.hydra.queueRunner`, such as the
        gRPC endpoint used by `hydra-builder` agents. `grpc.address` defaults
        to `[::1]` upstream, so set it to `[::]` or `0.0.0.0` to accept remote
        builders.
      '';
    };
    evaluatorSettings = mkOption {
      type = attrs;
      default = { };
      description = ''
        Options assigned to {option}`services.hydra.evaluatorSettings`, written
        to {file}`/etc/hydra/evaluator.toml`, such as `evaluator_workers` and
        `eval_timeout`.
      '';
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.hydra`.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [ cfg.port ];
    };

    # The Perl services also load Nix through Hydra's Nix bindings.
    systemd.services =
      lib.mkIf ((nixSecrets.enable or false) && nixSecrets.group != null && nixSecrets.group != "wheel")
        {
          hydra-init = nixAccess;
          hydra-server = nixAccess;
          hydra-queue-runner = nixAccess;
          hydra-evaluator = nixAccess;
          hydra-update-gc-roots = nixAccess;
          hydra-send-stats = nixAccess;
          hydra-notify = nixAccess;
        };

    services.hydra = lib.mkMerge [
      (
        {
          inherit (cfg)
            enable
            hydraURL
            port
            listenHost
            notificationSender
            smtpHost
            useSubstitutes
            minimumDiskFree
            minimumDiskFreeEvaluator
            ;
        }
        // (lib.optionalAttrs (cfg.extraConfig != "") {
          extraConfig = lib.mkAfter cfg.extraConfig;
        })
        // (lib.optionalAttrs (cfg.queueRunner != { }) {
          inherit (cfg) queueRunner;
        })
        // (lib.optionalAttrs (cfg.evaluatorSettings != { }) {
          inherit (cfg) evaluatorSettings;
        })
      )
      cfg.extraOptions
    ];
  };
}
