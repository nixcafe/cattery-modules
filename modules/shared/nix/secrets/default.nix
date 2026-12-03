{
  config,
  lib,
  namespace,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib) mkAfter;
  inherit (lib.${namespace}.secrets) mkAppSecretsOption;
  inherit (config.${namespace}.secrets) files;

  cfgParent = config.${namespace}.nix;
  cfg = cfgParent.secrets;
in
{
  # Extra nix.conf settings, such as access tokens, kept in an encrypted file.
  options.${namespace}.nix.secrets = mkAppSecretsOption {
    enable = false;
    appName = "nix";
    dirPath = "nix";
    fixedConfig = [
      {
        name = "encryptedPath";
        fileName = "encrypted.conf";
      }
    ];
    scope = "hosts-global";
    currentInfo = {
      inherit host;
      user = config.${namespace}.user.name;
    };
    buildTargetPath = name: files.${name}.path;
    owner = "root";
    mode = "0444";
  };

  config = lib.mkIf cfg.enable {
    ${namespace}.secrets = cfg.secretMappingFiles;
    # Installed below `/etc/nix` by default.
    environment.etc = lib.mkIf cfg.etc.enable cfg.etc.files;

    nix.extraOptions = mkAfter ''
      !include ${
        if cfg.etc.enable then "/etc/${cfg.files.encryptedPath.source}" else cfg.files.encryptedPath.target
      }
    '';
  };
}
