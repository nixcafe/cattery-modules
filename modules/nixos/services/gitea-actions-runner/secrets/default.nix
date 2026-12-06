{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib) mapAttrsToList;
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.services.gitea-actions-runner;
  cfg = cfgParent.secrets;
in
{
  options.${namespace}.services.gitea-actions-runner.secrets = mkAppSecretsOption {
    enable = cfgParent.enable && config.${namespace}.secrets.enable;
    appName = "gitea actions runner";
    dirPath = "gitea-runner/env";
    scope = "hosts-global";
    configNames = mapAttrsToList (_: value: "${value.name}.env") cfgParent.instances;
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    # systemd reads `tokenFile` as root through `LoadCredential=`.
    owner = "root";
    mode = "0400";
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;
    # Installed below `/etc/gitea-runner/env` by default.
    environment.etc = lib.mkIf cfg.etc.enable cfg.etc.files;
  };
}
