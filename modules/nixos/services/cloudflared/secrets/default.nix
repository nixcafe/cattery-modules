{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib) foldl';
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.services.cloudflared;
  cfg = cfgParent.secrets;
in
{
  options.${namespace}.services.cloudflared.secrets = mkAppSecretsOption {
    enable = cfgParent.enable && config.${namespace}.secrets.enable;
    appName = "cloudflared";
    dirPath = "cloudflared/credentials";
    configNames =
      let
        names = builtins.attrNames cfgParent.tunnels;
      in
      foldl' (
        acc: name:
        acc
        ++ [
          "${name}.json"
        ]
      ) [ ] names;
    scope = "shared-global";
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    # systemd reads `credentialsFile` as root through `LoadCredential=`.
    owner = "root";
    mode = "0400";
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;
    # Installed below `/etc/cloudflared/credentials` by default.
    environment.etc = lib.mkIf cfg.etc.enable cfg.etc.files;
  };
}
