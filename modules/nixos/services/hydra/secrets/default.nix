{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib) mkIf optional;
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.services.hydra;
  cfg = cfgParent.secrets;
in
{
  options.${namespace}.services.hydra.secrets = mkAppSecretsOption {
    enable = cfgParent.enable && cfgParent.cacheSigningKey.enable && config.${namespace}.secrets.enable;
    appName = "hydra";
    dirPath = "hydra";
    fixedConfig = optional (cfgParent.enable && cfgParent.cacheSigningKey.enable) {
      name = "cacheSigningKey";
      fileName = "cache-signing-key";
    };
    scope = "hosts-global";
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    owner = "hydra-www";
    group = "hydra";
    mode = "0400";
  };

  config = mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;

    services.hydra.extraConfig = lib.mkAfter ''
      binary_cache_secret_key_file = ${cfg.files.cacheSigningKey.target}
    '';
  };
}
