{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types mkBefore;

  cfg = config.${namespace}.services.forgejo;
in
{
  options.${namespace}.services.forgejo = with types; {
    enable = lib.mkEnableOption "Forgejo";
    dbBackend = mkOption {
      type = enum [
        "sqlite"
        "mysql"
        "postgresql"
      ];
      default = "sqlite";
      description = "Database backend of Forgejo.";
    };
    useWizard = mkOption {
      type = bool;
      default = false;
      description = "Whether to use {option}`configFile.settingsPath` instead of a generated configuration.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/forgejo/conf/app.ini";
        description = ''
          Path to the app.ini file copied into {option}`services.forgejo.customDir`
          when {option}`useWizard` is enabled. See
          <https://forgejo.org/docs/latest/admin/config-cheat-sheet>.
        '';
      };
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = ''
        Forgejo settings assigned to {option}`services.forgejo.settings`.
        See <https://forgejo.org/docs/latest/admin/config-cheat-sheet>.
      '';
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.forgejo`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.forgejo = lib.mkMerge [
      {
        inherit (cfg) enable useWizard settings;
        database.type =
          if cfg.dbBackend == "sqlite" then
            "sqlite3"
          else
            (if cfg.dbBackend == "postgresql" then "postgres" else cfg.dbBackend);
      }
      cfg.extraOptions
    ];

    systemd.services.forgejo = lib.mkIf cfg.useWizard (
      let
        configFile = "${cfg.configFile.settingsPath}";
        runConfig = "${config.services.forgejo.customDir}/conf/app.ini";
        pathConfig = "${config.services.forgejo.customDir}/conf/rootPath";
        staticRootPath = config.services.forgejo.settings.server.STATIC_ROOT_PATH;
        replaceSecretBin = "${pkgs.replace-secret}/bin/replace-secret";
      in
      {
        preStart = mkBefore ''
          function forgejo_custom_config {
            if [ -s '${configFile}' ]; then
              cp -f '${configFile}' '${runConfig}'
              chmod u+w '${runConfig}'
              echo '${staticRootPath}' > '${pathConfig}'
              ${replaceSecretBin} '#staticRootPath#' '${pathConfig}' '${runConfig}'
              rm -f '${pathConfig}'
              chmod u-w '${runConfig}'
            fi
          }
          (umask 027; forgejo_custom_config)
        '';
      }
    );
  };
}
