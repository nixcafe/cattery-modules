{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.system.fileSystems.samba;
  cfg = cfgParent.secrets;
in
{
  options.${namespace}.system.fileSystems.samba.secrets = mkAppSecretsOption {
    enable = cfgParent.enable && config.${namespace}.secrets.enable;
    appName = "samba";
    dirPath = "samba/secrets";
    configNames = map (name: "${name}.conf") (builtins.attrNames cfgParent.client);
    scope = "shared-global";
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    owner = "root";
    mode = "0400";
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;
    # Installed below `/etc/samba/secrets` by default.
    environment.etc = lib.mkIf cfg.etc.enable cfg.etc.files;
  };
}
