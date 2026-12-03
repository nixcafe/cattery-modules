{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib) optional;
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.services.postgresql;
  cfg = cfgParent.secrets;
in
{
  options.${namespace}.services.postgresql.secrets = mkAppSecretsOption {
    enable = cfgParent.enable && config.${namespace}.secrets.enable;
    appName = "postgresql";
    dirPath = "postgresql";
    fixedConfig = optional cfgParent.useWizard {
      name = "settingsPath";
      fileName = "postgresql.conf";
    };
    scope = "hosts-global";
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    owner = "postgres";
    mode = "0400";
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;
    # Installed below `/etc/postgresql` by default.
    environment.etc = lib.mkIf cfg.etc.enable cfg.etc.files;
  };
}
