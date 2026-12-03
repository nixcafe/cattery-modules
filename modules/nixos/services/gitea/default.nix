{
  pkgs,
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types mkBefore;

  cfg = config.${namespace}.services.gitea;
in
{
  options.${namespace}.services.gitea = with types; {
    enable = lib.mkEnableOption "Gitea";
    dbBackend = mkOption {
      type = enum [
        "sqlite"
        "mysql"
        "postgresql"
      ];
      default = "sqlite";
      description = "Database backend of Gitea.";
    };
    useWizard = mkOption {
      type = types.bool;
      default = false;
      description = "Whether to use {option}`configFile.settingsPath` instead of a generated configuration.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/gitea/conf/app.ini";
        description = ''
          Path to the app.ini file copied into {option}`services.gitea.customDir`
          when {option}`useWizard` is enabled. See
          <https://docs.gitea.com/administration/config-cheat-sheet>.
        '';
      };
    };
    settings = mkOption {
      type = attrs;
      default = { };
      description = ''
        Gitea settings assigned to {option}`services.gitea.settings`.
        See <https://docs.gitea.com/administration/config-cheat-sheet>.
      '';
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.gitea`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.gitea = lib.mkMerge [
      {
        inherit (cfg) enable settings;
        database.type =
          if cfg.dbBackend == "sqlite" then
            "sqlite3"
          else
            (if cfg.dbBackend == "postgresql" then "postgres" else cfg.dbBackend);
      }
      cfg.extraOptions
    ];

    systemd.services.gitea = lib.mkIf cfg.useWizard (
      let
        configFile = "${cfg.configFile.settingsPath}";
        runConfig = "${config.services.gitea.customDir}/conf/app.ini";
        pathConfig = "${config.services.gitea.customDir}/conf/rootPath";
        staticRootPath = config.services.gitea.settings.server.STATIC_ROOT_PATH;
        replaceSecretBin = "${pkgs.replace-secret}/bin/replace-secret";
      in
      {
        preStart = mkBefore ''
          function gitea_custom_config {
            if [ -s '${configFile}' ]; then
              cp -f '${configFile}' '${runConfig}'
              chmod u+w '${runConfig}'
              echo '${staticRootPath}' > '${pathConfig}'
              ${replaceSecretBin} '#staticRootPath#' '${pathConfig}' '${runConfig}'
              rm -f '${pathConfig}'
              chmod u-w '${runConfig}'
            fi
          }
          (umask 027; gitea_custom_config)
        '';
      }
    );
  };
}
