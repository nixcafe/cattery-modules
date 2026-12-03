{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib)
    mkOption
    types
    optionalAttrs
    ;

  cfg = config.${namespace}.services.postgresql;
in
{
  options.${namespace}.services.postgresql = with types; {
    enable = lib.mkEnableOption "PostgreSQL";
    package = mkOption {
      type = nullOr package;
      default = null;
      description = ''
        PostgreSQL package to use, or `null` to keep the default of
        {option}`services.postgresql.package`.
      '';
    };
    dataDir = mkOption {
      type = nullOr path;
      default = null;
      example = "/data/postgresql";
      description = ''
        Data directory of PostgreSQL, or `null` to use the nixpkgs default
        {file}`/var/lib/postgresql/<version>`. A custom directory must exist
        and be owned by `postgres:postgres`.

        With {option}`useWizard` enabled, the included configuration file must
        not set `data_directory`.
      '';
    };
    openFirewall = mkOption {
      type = bool;
      default = false;
      description = "Whether to open the PostgreSQL port in the firewall.";
    };
    enableTCPIP = lib.mkEnableOption "TCP/IP connections on all network interfaces";
    useWizard = mkOption {
      type = bool;
      default = false;
      description = "Whether to include {option}`configFile.settingsPath` at the end of {file}`postgresql.conf`.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/postgresql/postgresql.conf";
        description = ''
          Configuration file included at the end of {file}`postgresql.conf`
          when {option}`useWizard` is enabled, so its settings take precedence.
          See <https://www.postgresql.org/docs/current/runtime-config.html>.
        '';
      };
    };
    settings = mkOption {
      type = types.submodule {
        freeformType = attrsOf (oneOf [
          bool
          float
          int
          str
        ]);
        options = {
          port = mkOption {
            type = port;
            default = 5432;
            description = "Port PostgreSQL listens on.";
          };
        };
      };
      default = { };
      description = "PostgreSQL configuration. Ignored when {option}`useWizard` is enabled.";
    };
    enableJIT = lib.mkEnableOption "JIT support";
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.postgresql`.";
    };
    ensureDatabases = mkOption {
      type = listOf str;
      default = [ ];
      example = [
        "hydra"
        "nextcloud"
      ];
      description = "Databases to create if missing. Existing databases are never deleted.";
    };
    ensureUsers = mkOption {
      type = listOf attrs;
      default = [ ];
      example = literalExpression ''
        [
          {
            name = "hydra";
            ensureDBOwnership = true;
          }
        ]
      '';
      description = "Users assigned to {option}`services.postgresql.ensureUsers`.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.firewall = lib.mkIf cfg.openFirewall {
      allowedTCPPorts = [ cfg.settings.port ];
    };
    services.postgresql = lib.mkMerge [
      (
        {
          enable = true;
          inherit (cfg)
            enableJIT
            ensureDatabases
            ensureUsers
            enableTCPIP
            ;
        }
        // optionalAttrs (cfg.dataDir != null) {
          inherit (cfg) dataDir;
        }
        // optionalAttrs (!cfg.useWizard) {
          inherit (cfg) settings;
        }
        // (optionalAttrs (cfg.package != null) {
          inherit (cfg) package;
        })
      )
      cfg.extraOptions
    ];

    systemd.services.postgresql.preStart = lib.mkIf cfg.useWizard (
      lib.mkAfter ''
        p="${config.services.postgresql.dataDir}/postgresql.conf"
        cat "$p" > "$p.tmp"
        echo >> "$p.tmp"
        echo "include = '${cfg.configFile.settingsPath}'" >> "$p.tmp"
        mv "$p.tmp" "$p"
      ''
    );
  };
}
