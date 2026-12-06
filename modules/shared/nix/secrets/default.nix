{
  config,
  lib,
  namespace,
  options,
  purr ? { },
  ...
}:
let
  host = purr.meta.host or "localhost";
  isDarwin = purr.meta.isDarwin or false;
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
    group = if isDarwin then "admin" else "nix-secrets";
    mode = "0440";
  };

  config = lib.mkIf cfg.enable {
    users.groups.nix-secrets = lib.mkIf (!isDarwin) {
      members = lib.mkIf (options ? ${namespace}.user.name) [ config.${namespace}.user.name ];
    };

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
