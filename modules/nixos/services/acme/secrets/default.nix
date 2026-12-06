{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib) unique;
  inherit (lib.${namespace}.utils) getRootDomain;
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.services.acme;
  cfg = cfgParent.secrets;
in
{
  options.${namespace}.services.acme.secrets = mkAppSecretsOption {
    enable = cfgParent.enable && config.${namespace}.secrets.enable;
    appName = "acme";
    dirPath = "acme/env";
    configNames = unique (
      map (name: "${getRootDomain name}.env") (
        builtins.attrNames (
          lib.filterAttrs (_: cert: (cert.environmentFile or null) == null) cfgParent.certs
        )
      )
    );
    scope = "shared-global";
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    # systemd reads EnvironmentFile= as root.
    owner = "root";
    mode = "0400";
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;
    # Installed below `/etc/acme/env` by default.
    environment.etc = lib.mkIf cfg.etc.enable cfg.etc.files;
  };
}
