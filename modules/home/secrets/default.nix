{
  inputs,
  purr ? { },
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  host = purr.meta.host or "localhost";
  inherit (lib)
    mkOption
    mkEnableOption
    concatMapAttrs
    types
    optionalAttrs
    ;
  inherit (lib.${namespace}.secrets) secretFileOptions secretSetOptions toAgeSecrets;
  inherit (config.age) secrets;

  cfg = config.${namespace}.secrets;

  homeDir = config.${namespace}.user.home;

  secretFileType =
    { filePrefixPath, secretPrefixName, ... }:
    types.submodule (
      { name, config, ... }:
      {
        options = secretFileOptions {
          inherit
            name
            config
            filePrefixPath
            secretPrefixName
            ;
          ageSecrets = secrets;
          inherit (cfg) secretsPath;
        };
      }
    );
in
{
  options.${namespace}.secrets = {
    enable = mkEnableOption "agenix secrets";
    secretsDir = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Value of {option}`age.secretsDir`, or `null` to keep the agenix default.";
    };
    secretsMountPoint = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = ''
        Value of {option}`age.secretsMountPoint`, or `null` to keep the agenix
        default.
      '';
    };
    secretsPath = mkOption {
      type = types.path;
      default = "${homeDir}/agenix";
      description = "Directory containing the age-encrypted secret files.";
    };
    # Secrets of this host.
    hosts = secretSetOptions {
      prefixPath = "hosts/${host}/";
      mkFileType = secretFileType;
    };
    # Secrets shared by all hosts.
    shared = secretSetOptions {
      prefixPath = "shared/";
      mkFileType = secretFileType;
    };
    files = mkOption {
      type = types.attrs;
      default = (toAgeSecrets cfg.shared) // (toAgeSecrets cfg.hosts);
      readOnly = true;
      description = "All secrets from {option}`hosts` and {option}`shared`, keyed by secret name.";
    };
  };

  config = lib.mkIf cfg.enable {
    # agenix CLI
    home.packages = [
      inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];

    age = {
      secrets = concatMapAttrs (name: item: {
        ${name} = builtins.removeAttrs item [ "path" ];
      }) cfg.files;
    }
    // optionalAttrs (cfg.secretsDir != null) {
      inherit (cfg) secretsDir;
    }
    // optionalAttrs (cfg.secretsMountPoint != null) {
      inherit (cfg) secretsMountPoint;
    };
  };
}
