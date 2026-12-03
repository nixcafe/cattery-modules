{
  config,
  lib,
  namespace,
  ...
}:
let
  inherit (lib) mkOption types mkForce;

  cfg = config.${namespace}.services.vaultwarden;
in
{
  options.${namespace}.services.vaultwarden = with types; {
    enable = lib.mkEnableOption "Vaultwarden";
    dbBackend = lib.mkOption {
      type = enum [
        "sqlite"
        "mysql"
        "postgresql"
      ];
      default = "sqlite";
      description = "Database backend of Vaultwarden.";
    };
    configFile = {
      settingsPath = mkOption {
        type = path;
        default = "/etc/vaultwarden/vaultwarden.env";
        description = ''
          Environment file with the Vaultwarden configuration. See
          <https://github.com/dani-garcia/vaultwarden/blob/main/.env.template>.
        '';
      };
    };
    extraOptions = mkOption {
      type = attrs;
      default = { };
      description = "Additional options merged into `services.vaultwarden`.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.vaultwarden = lib.mkMerge [
      {
        enable = true;
        inherit (cfg) dbBackend;
        # Configure through environmentFile only
        config = mkForce { };
        environmentFile = cfg.configFile.settingsPath;
      }
      cfg.extraOptions
    ];
  };

}
